package com.example.bank;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class ApiController {
    record Credentials(String username, String password) {}
    record Payment(String to, BigDecimal amount) {}

    private final BankService bank;
    private final AccountRepo accounts;
    private final TxnRepo txns;

    public ApiController(BankService bank, AccountRepo accounts, TxnRepo txns) {
        this.bank = bank;
        this.accounts = accounts;
        this.txns = txns;
    }

    @PostMapping("/register")
    public void register(@RequestBody Credentials c) {
        bank.register(c.username(), c.password());
    }

    @PostMapping("/login")
    public Map<String, String> login(@RequestBody Credentials c) {
        return Map.of("token", bank.login(c.username(), c.password()).token);
    }

    @GetMapping("/account")
    public Map<String, Object> account(@RequestHeader("X-Token") String token) {
        return view(bank.auth(token));
    }

    @PostMapping("/transfer")
    public void transfer(@RequestHeader("X-Token") String token, @RequestBody Payment p) {
        bank.pay(bank.auth(token).accountNumber, p.to(), p.amount(), "TRANSFER");
    }

    @PostMapping("/bill")
    public void bill(@RequestHeader("X-Token") String token, @RequestBody Payment p) {
        bank.pay(bank.auth(token).accountNumber, p.to(), p.amount(), "BILL");
    }

    @GetMapping("/transactions")
    public List<Txn> history(@RequestHeader("X-Token") String token) {
        String n = bank.auth(token).accountNumber;
        return txns.findByFromAccountOrToAccountOrderByCreatedAtDesc(n, n);
    }

    @GetMapping("/admin/accounts")
    public List<Map<String, Object>> all(@RequestHeader("X-Token") String token) {
        requireAdmin(token);
        return accounts.findAll().stream().map(this::view).toList();
    }

    @PostMapping("/admin/accounts/{id}/freeze")
    public void freeze(@RequestHeader("X-Token") String token, @PathVariable Long id,
                       @RequestParam boolean frozen) {
        requireAdmin(token);
        Account a = accounts.findById(id)
            .orElseThrow(() -> BankService.error(HttpStatus.NOT_FOUND, "Account not found"));
        a.frozen = frozen;
        accounts.save(a);
    }

    private void requireAdmin(String token) {
        if (!bank.auth(token).admin)
            throw BankService.error(HttpStatus.FORBIDDEN, "Admin only");
    }

    private Map<String, Object> view(Account a) {
        return Map.of("id", a.id, "username", a.username, "accountNumber", a.accountNumber,
                      "balance", a.balance, "admin", a.admin, "frozen", a.frozen);
    }
}
