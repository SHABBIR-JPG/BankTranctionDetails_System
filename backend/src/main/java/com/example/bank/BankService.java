package com.example.bank;

import java.math.BigDecimal;
import java.security.SecureRandom;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class BankService implements CommandLineRunner {
    private final AccountRepo accounts;
    private final TxnRepo txns;
    private final BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();
    private final SecureRandom random = new SecureRandom();

    @Value("${app.admin-password}")
    private String adminPassword;

    public BankService(AccountRepo accounts, TxnRepo txns) {
        this.accounts = accounts;
        this.txns = txns;
    }

    static ResponseStatusException error(HttpStatus status, String message) {
        return new ResponseStatusException(status, message);
    }

    @Override
    public void run(String... args) {
        if (!adminPassword.isBlank() && accounts.findByUsername("admin").isEmpty()) {
            Account a = newAccount("admin", adminPassword);
            a.admin = true;
            accounts.save(a);
        }
    }

    private Account newAccount(String username, String password) {
        Account a = new Account();
        a.username = username;
        a.passwordHash = encoder.encode(password);
        a.accountNumber = String.valueOf(1_000_000_000L + random.nextInt(900_000_000));
        return a;
    }

    public void register(String username, String password) {
        if (username == null || username.isBlank() || password == null || password.length() < 8)
            throw error(HttpStatus.BAD_REQUEST, "Username required; password needs 8+ characters");
        if (username.equalsIgnoreCase("admin") || accounts.findByUsername(username).isPresent())
            throw error(HttpStatus.CONFLICT, "Username not available");
        Account a = newAccount(username, password);
        a.balance = new BigDecimal("10000.00"); // demo money
        accounts.save(a);
    }

    public Account login(String username, String password) {
        Account a = accounts.findByUsername(username)
            .filter(x -> password != null && encoder.matches(password, x.passwordHash))
            .orElseThrow(() -> error(HttpStatus.UNAUTHORIZED, "Wrong username or password"));
        a.token = UUID.randomUUID().toString();
        return accounts.save(a);
    }

    public Account auth(String token) {
        return accounts.findByToken(token)
            .orElseThrow(() -> error(HttpStatus.UNAUTHORIZED, "Please log in again"));
    }

    /** type is TRANSFER (to = account number) or BILL (to = biller name). */
    @Transactional
    public void pay(String fromNumber, String to, BigDecimal amount, String type) {
        if (amount == null || amount.signum() <= 0 || amount.stripTrailingZeros().scale() > 2)
            throw error(HttpStatus.BAD_REQUEST, "Enter a valid amount");
        if (to == null || to.isBlank() || to.equals(fromNumber))
            throw error(HttpStatus.BAD_REQUEST, "Enter a valid recipient");

        boolean transfer = type.equals("TRANSFER");
        Account from;
        Account target = null;
        // Lock in a fixed order so two opposite transfers cannot deadlock
        if (transfer && to.compareTo(fromNumber) < 0) {
            target = lock(to);
            from = lock(fromNumber);
        } else {
            from = lock(fromNumber);
            if (transfer) target = lock(to);
        }

        if (from.frozen) throw error(HttpStatus.FORBIDDEN, "Account is frozen");
        if (from.balance.compareTo(amount) < 0)
            throw error(HttpStatus.BAD_REQUEST, "Insufficient balance");

        from.balance = from.balance.subtract(amount);
        if (target != null) target.balance = target.balance.add(amount);

        Txn t = new Txn();
        t.fromAccount = fromNumber;
        t.toAccount = to;
        t.amount = amount;
        t.type = type;
        txns.save(t);
    }

    private Account lock(String number) {
        return accounts.lockByNumber(number)
            .orElseThrow(() -> error(HttpStatus.NOT_FOUND, "Account not found"));
    }
}
