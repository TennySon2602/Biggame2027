package com.chronos.shared

import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.util.Base64
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

@Serializable
data class TokenClaims(
    val accountId: String,
    val email: String,
    val role: String,
    val exp: Long
)

/**
 * Stateless HMAC-SHA256 Token cho kien truc Microservices:
 * auth-service phat hanh token, cac microservice khac tu xac thuc khong can chia se RAM.
 */
object TokenManager {
    private val json = Json { ignoreUnknownKeys = true }
    private val secret: String
        get() = System.getenv("JWT_SECRET") ?: "chronos-realm-uat-secret-key-2026"

    fun issue(accountId: String, email: String, role: String, ttlSeconds: Long = 86400): String {
        val claims = TokenClaims(accountId, email, role, (System.currentTimeMillis() / 1000) + ttlSeconds)
        val payloadB64 = Base64.getUrlEncoder().withoutPadding().encodeToString(json.encodeToString(claims).toByteArray(Charsets.UTF_8))
        val sigB64 = sign(payloadB64)
        return "$payloadB64.$sigB64"
    }

    fun verify(rawAuthHeader: String?): TokenClaims? {
        if (rawAuthHeader.isNullOrBlank()) return null
        val token = rawAuthHeader.removePrefix("Bearer ").trim()
        val parts = token.split(".")
        if (parts.size != 2) return null
        val expectedSig = sign(parts[0])
        if (expectedSig != parts[1]) return null
        return try {
            val payloadJson = String(Base64.getUrlDecoder().decode(parts[0]), Charsets.UTF_8)
            val claims = json.decodeFromString<TokenClaims>(payloadJson)
            if (claims.exp < System.currentTimeMillis() / 1000) null else claims
        } catch (_: Exception) {
            null
        }
    }

    private fun sign(data: String): String {
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(secret.toByteArray(Charsets.UTF_8), "HmacSHA256"))
        return Base64.getUrlEncoder().withoutPadding().encodeToString(mac.doFinal(data.toByteArray(Charsets.UTF_8)))
    }
}
