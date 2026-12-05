package com.example.bank;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TxnRepo extends JpaRepository<Txn, Long> {
    List<Txn> findByFromAccountOrToAccountOrderByCreatedAtDesc(String from, String to);
}
