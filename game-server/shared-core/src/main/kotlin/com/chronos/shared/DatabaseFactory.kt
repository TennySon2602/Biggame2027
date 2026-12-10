package com.chronos.shared

import com.zaxxer.hikari.HikariConfig
import com.zaxxer.hikari.HikariDataSource
import java.io.File
import java.sql.Connection
import javax.sql.DataSource

object DatabaseFactory {
    @Volatile
    private var dataSource: HikariDataSource? = null

    fun createDataSource(
        jdbcUrl: String = System.getenv("DB_URL")
            ?: "jdbc:h2:tcp://127.0.0.1:9092/~/chronos_realm_uat;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH",
        username: String = System.getenv("DB_USER") ?: "sa",
        password: String = System.getenv("DB_PASSWORD") ?: ""
    ): HikariDataSource {
        val normalizedUrl = if (jdbcUrl.startsWith("jdbc:postgresql:") && !jdbcUrl.contains("stringtype=")) {
            val sep = if (jdbcUrl.contains("?")) "&" else "?"
            "${jdbcUrl}${sep}stringtype=unspecified&prepareThreshold=0"
        } else {
            jdbcUrl
        }
        val config = HikariConfig().apply {
            this.jdbcUrl = normalizedUrl
            this.username = username
            this.password = password
            this.maximumPoolSize = 10
            this.minimumIdle = 2
            this.connectionTimeout = 10000
            this.driverClassName = if (normalizedUrl.startsWith("jdbc:postgresql:")) {
                "org.postgresql.Driver"
            } else {
                "org.h2.Driver"
            }
        }
        return HikariDataSource(config)
    }

    @Synchronized
    fun getDataSource(): DataSource {
        if (dataSource == null) {
            dataSource = createDataSource()
        }
        return dataSource!!
    }

    fun <T> withConnection(block: (Connection) -> T): T {
        return getDataSource().connection.use { conn -> block(conn) }
    }

    fun initSchema(ds: DataSource = getDataSource(), schemaFileOverride: File? = null) {
        // Khi kết nối PostgreSQL / Supabase từ xa, schema đã được chạy qua supabase_schema.sql
        val dbUrl = System.getenv("DB_URL") ?: ""
        if (schemaFileOverride == null && dbUrl.startsWith("jdbc:postgresql:") && System.getenv("AUTO_INIT_SCHEMA") != "true") {
            return
        }
        val candidates = listOfNotNull(
            schemaFileOverride,
            File("db/schema.sql"),
            File("../db/schema.sql"),
            File("game-server/db/schema.sql")
        )
        val schemaFile = candidates.firstOrNull { it.exists() }
            ?: throw IllegalStateException("Khong tim thay file db/schema.sql (da kiem tra: ${candidates.map { it.absolutePath }})")

        val sqlText = schemaFile.readText(Charsets.UTF_8)
        val statements = sqlText
            .lines()
            .filterNot { it.trim().startsWith("--") }
            .joinToString("\n")
            .split(";")
            .map { it.trim() }
            .filter { it.isNotEmpty() }

        ds.connection.use { conn ->
            conn.autoCommit = false
            try {
                conn.createStatement().use { stmt ->
                    for (sql in statements) {
                        stmt.execute(sql)
                    }
                }
                conn.commit()
            } catch (e: Exception) {
                conn.rollback()
                throw RuntimeException("Loi khoi tao SQL schema: ${e.message}", e)
            }
        }
    }
}
