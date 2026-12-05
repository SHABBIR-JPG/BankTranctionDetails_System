package com.example.bank;

import jakarta.persistence.*;
import java.math.BigDecimal;

/** One user with one account (kept simple for a starter project). */
@Entity
@Table(name = "accounts")
public class Account {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    public Long id;
    @Column(unique = true, nullable = false)
    public String username;
    @Column(nullable = false)
    public String passwordHash;
    @Column(unique = true, nullable = false)
    public String accountNumber;
    @Column(nullable = false, precision = 19, scale = 2)
    public BigDecimal balance = BigDecimal.ZERO;
    public boolean admin;
    public boolean frozen;
    public String token;
}
