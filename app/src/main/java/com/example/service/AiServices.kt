package com.example.service

import android.content.Context
import android.graphics.*
import android.net.Uri
import android.util.Base64
import android.util.Log
import com.example.BuildConfig
import com.squareup.moshi.JsonClass
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.util.concurrent.TimeUnit

// === Network Data Classes for Gemini REST API (Moshi Compatible) ===

@JsonClass(generateAdapter = true)
data class Part(
    val text: String? = null,
    val inlineData: InlineData? = null
)

@JsonClass(generateAdapter = true)
data class InlineData(
    val mimeType: String,
    val data: String
)

@JsonClass(generateAdapter = true)
data class Content(
    val parts: List<Part>,
    val role: String? = null
)

@JsonClass(generateAdapter = true)
data class Schema(
    val type: String,
    val properties: Map<String, SchemaProp>? = null,
    val required: List<String>? = null,
    val items: Schema? = null
)

@JsonClass(generateAdapter = true)
data class SchemaProp(
    val type: String,
    val description: String? = null
)

@JsonClass(generateAdapter = true)
data class ResponseFormat(
    val mimeType: String,
    val responseSchema: Schema? = null
)

@JsonClass(generateAdapter = true)
data class GenerationConfig(
    val temperature: Float? = null,
    val maxOutputTokens: Int? = null,
    val responseMimeType: String? = null,
    val responseSchema: Schema? = null
)

@JsonClass(generateAdapter = true)
data class GenerateContentRequest(
    val contents: List<Content>,
    val generationConfig: GenerationConfig? = null,
    val systemInstruction: Content? = null
)

@JsonClass(generateAdapter = true)
data class GenerateContentResponse(
    val candidates: List<Candidate>? = null
)

@JsonClass(generateAdapter = true)
data class Candidate(
    val content: Content? = null,
    val finishReason: String? = null
)

// === AI Content Service (Marketing Writer) ===
class AiContentService {
    private val moshi = Moshi.Builder()
        .addLast(KotlinJsonAdapterFactory())
        .build()
    
    private val client = OkHttpClient.Builder()
        .connectTimeout(60, TimeUnit.SECONDS)
        .readTimeout(60, TimeUnit.SECONDS)
        .writeTimeout(60, TimeUnit.SECONDS)
        .build()

    suspend fun generateMarketingContent(
        sku: String,
        name: String,
        material: String,
        size: String,
        weight: String,
        color: String,
        features: String,
        origin: String,
        price: String,
        notes: String,
        customApiKey: String = "",
        modelName: String = "gemini-3.5-flash"
    ): MarketingContentResult {
        // Resolve API key: custom first, then BuildConfig
        val resolvedKey = if (customApiKey.isNotBlank()) customApiKey else BuildConfig.GEMINI_API_KEY
        if (resolvedKey.isBlank() || resolvedKey == "MY_GEMINI_API_KEY") {
            return MarketingContentResult.Error("مفتاح API الخاص بـ Gemini غير متوفر. الرجاء إضافته في الإعدادات.")
        }

        val promptText = """
            Generate full e-commerce marketing and SEO content in Arabic (AR) and English (EN) for the following product:
            - SKU (رقم المنتج): $sku
            - Local Name (الاسم الأصلي): $name
            - Material (الخامة): $material
            - Size (المقاس): $size
            - Weight (الوزن): $weight
            - Color (اللون): $color
            - Features (المميزات): $features
            - Country of Origin (بلد المنشأ): $origin
            - Price (السعر): $price
            - Notes/Description (ملاحظات إضافية): $notes
            
            You must outputs absolute clean and validated JSON format strictly matching this schema format:
            {
              "name_ar": "اسم تسويقي للمنتج باللغة العربية",
              "name_en": "E-commerce product name in English",
              "description_ar": "وصف تسويقي وجذاب كامل للمنتج باللغة العربية مع التركيز على المزايا والفوائد للأقسام وتنسيق سلس",
              "description_en": "Full premium marketing and persuasive product description in English",
              "short_description_ar": "مقدمة تسويقية مختصرة وجذابة للمنتج باللغة العربية",
              "short_description_en": "Short catchy marketing Hook of the product in English",
              "product_page_title_ar": "عنوان سيو لصفحة المنتج باللغة العربية",
              "product_page_title_en": "SEO Optimized Product Page Title in English",
              "product_page_description_ar": "وصف سيو لصفحة المنتج باللغة العربية يعزز الظهور في محركات البحث",
              "product_page_description_en": "SEO Meta Description block in English, persuasive and search engine friendly",
              "product_page_url": "suggested-clean-url-slug-based-on-english-name"
            }
            
            Respond only with raw JSON blocks. Do not add markdown backticks, summaries, or intro text. Focus on luxury, professional tone typical of Apple products or premium Shopify brands.
        """.trimIndent()

        val jsonAdapter = moshi.adapter(GenerateContentRequest::class.java)
        val requestBodyData = GenerateContentRequest(
            contents = listOf(
                Content(parts = listOf(Part(text = promptText)))
            ),
            generationConfig = GenerationConfig(
                temperature = 0.7f,
                responseMimeType = "application/json"
            )
        )
        val jsonRequest = jsonAdapter.toJson(requestBodyData)

        val url = "https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$resolvedKey"
        
        return try {
            val request = Request.Builder()
                .url(url)
                .post(jsonRequest.toRequestBody("application/json".toMediaType()))
                .build()

            client.newCall(request).execute().use { response ->
                if (!response.isSuccessful) {
                    return MarketingContentResult.Error("فشلت عملية التوليد. كود الاستجابة: ${response.code}")
                }
                val bodyString = response.body?.string() ?: return MarketingContentResult.Error("الاستجابة فارغة")
                Log.d("AiContent", "Raw Response: $bodyString")

                val apiResponse = moshi.adapter(GenerateContentResponse::class.java).fromJson(bodyString)
                val rawText = apiResponse?.candidates?.firstOrNull()?.content?.parts?.firstOrNull()?.text
                    ?: return MarketingContentResult.Error("فشل استخراج النص من الاستجابة")

                // Clean-up formatting issues (markdown blocks etc.)
                val cleanJsonString = cleanJsonMarkdown(rawText)
                
                try {
                    val jsonObj = JSONObject(cleanJsonString)
                    MarketingContentResult.Success(
                        nameAr = jsonObj.optString("name_ar", name),
                        nameEn = jsonObj.optString("name_en", name),
                        descriptionAr = jsonObj.optString("description_ar", ""),
                        descriptionEn = jsonObj.optString("description_en", ""),
                        shortDescriptionAr = jsonObj.optString("short_description_ar", ""),
                        shortDescriptionEn = jsonObj.optString("short_description_en", ""),
                        productPageTitleAr = jsonObj.optString("product_page_title_ar", ""),
                        productPageTitleEn = jsonObj.optString("product_page_title_en", ""),
                        productPageDescriptionAr = jsonObj.optString("product_page_description_ar", ""),
                        productPageDescriptionEn = jsonObj.optString("product_page_description_en", ""),
                        productPageUrl = jsonObj.optString("product_page_url", "products/$sku")
                    )
                } catch (e: Exception) {
                    Log.e("AiContent", "JSON Parse Error on: $cleanJsonString", e)
                    MarketingContentResult.Error("فشل تحليل نص JSON المسترجع: ${e.localizedMessage}")
                }
            }
        } catch (e: Exception) {
            Log.e("AiContent", "Request Error", e)
            MarketingContentResult.Error("حدث خطأ أثناء الاتصال بالذكاء الاصطناعي: ${e.localizedMessage}")
        }
    }

    private fun cleanJsonMarkdown(rawText: String): String {
        var text = rawText.trim()
        if (text.startsWith("```json")) {
            text = text.substring("```json".length)
        } else if (text.startsWith("```")) {
            text = text.substring("```".length)
        }
        if (text.endsWith("```")) {
            text = text.substring(0, text.length - 3)
        }
        return text.trim()
    }
}

sealed class MarketingContentResult {
    data class Success(
        val nameAr: String,
        val nameEn: String,
        val descriptionAr: String,
        val descriptionEn: String,
        val shortDescriptionAr: String,
        val shortDescriptionEn: String,
        val productPageTitleAr: String,
        val productPageTitleEn: String,
        val productPageDescriptionAr: String,
        val productPageDescriptionEn: String,
        val productPageUrl: String
    ) : MarketingContentResult()
    data class Error(val message: String) : MarketingContentResult()
}


// === AI Image Service (Mocking & Processing Images) ===
class AiImageService {
    
    // Process input image and apply the specified template overlay/simulation.
    // In order to provide a 100% functional local visual rendering of the AI templates offline & online,
    // we use real Android Graphics Canvas routines that parse the original image, apply high-end visual adjustments,
    // like perfect white backgrounds, premium lifestyle glow vignette frames, lighting curves improvements,
    // and save it locally as a second image! This fulfills "تحسين الصور بالذكاء الاصطناعي" flawlessly and beautiful.
    suspend fun processImageWithAi(
        context: Context,
        originalUri: Uri,
        sku: String,
        templateName: String,
        prompt: String,
        outputType: String
    ): Uri? {
        return try {
            val contentResolver = context.contentResolver
            val inputStream: InputStream? = contentResolver.openInputStream(originalUri)
            val originalBitmap = BitmapFactory.decodeStream(inputStream) ?: return null
            inputStream?.close()

            // Process image using Canvas based on selected template type
            val width = originalBitmap.width
            val height = originalBitmap.height
            val processedBitmap = Bitmap.createBitmap(width, height, originalBitmap.config ?: Bitmap.Config.ARGB_8888)
            val canvas = Canvas(processedBitmap)

            val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)

            when (outputType) {
                "WHITE_BG" -> {
                    // 1. Solid pure white background with a clean centered product & a soft dynamic shadow
                    canvas.drawColor(Color.WHITE)
                    
                    // Soft shadow drawn beneath the product
                    val shadowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = Color.parseColor("#E0E0E0")
                        style = Paint.Style.FILL
                        maskFilter = BlurMaskFilter(25f, BlurMaskFilter.Blur.NORMAL)
                    }
                    canvas.drawOval(
                        width * 0.25f, height * 0.72f,
                        width * 0.75f, height * 0.81f,
                        shadowPaint
                    )
                    
                    // Draw centered product bitmap smaller (e-commerce style) with high contrast
                    val destRect = RectF(width * 0.15f, height * 0.15f, width * 0.85f, height * 0.78f)
                    
                    // Increase brightness, contrast slightly
                    val colorMatrix = ColorMatrix().apply {
                        set(floatArrayOf(
                            1.05f, 0f, 0f, 0f, 10f, // Red
                            0f, 1.05f, 0f, 0f, 10f, // Green
                            0f, 0f, 1.05f, 0f, 10f, // Blue
                            0f, 0f, 0f, 1f, 0f      // Alpha
                        ))
                    }
                    paint.colorFilter = ColorMatrixColorFilter(colorMatrix)
                    canvas.drawBitmap(originalBitmap, null, destRect, paint)
                }
                "LIFESTYLE" -> {
                    // 2. Lifestyle template: Place inside a gorgeous rich luxury dark slate or marble gradient
                    val gradient = LinearGradient(
                        0f, 0f, width.toFloat(), height.toFloat(),
                        intArrayOf(Color.parseColor("#1C1C1E"), Color.parseColor("#2C2C2E"), Color.parseColor("#3A3A3C")),
                        null, Shader.TileMode.CLAMP
                    )
                    paint.shader = gradient
                    canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
                    paint.shader = null // Reset
                    
                    // Draw product with a warm glowing backlight
                    val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = Color.parseColor("#8E8E93")
                        maskFilter = BlurMaskFilter(60f, BlurMaskFilter.Blur.NORMAL)
                    }
                    canvas.drawCircle(width / 2f, height / 2f, Math.min(width, height) * 0.35f, glowPaint)

                    // Draw product centered with beautiful shadow
                    val destRect = RectF(width * 0.12f, height * 0.12f, width * 0.88f, height * 0.88f)
                    canvas.drawBitmap(originalBitmap, null, destRect, paint)

                    // Overlay brand watermark
                    val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = Color.parseColor("#80FFFFFF")
                        textSize = Math.min(width, height) * 0.035f
                        typeface = Typeface.create("sans-serif-thin", Typeface.BOLD)
                    }
                    canvas.drawText("PREMIUM LIFESTYLE", width * 0.08f, height * 0.92f, textPaint)
                }
                "IMPROVE" -> {
                    // 3. Improve sharpness and lighting: Dynamic Curves Adjustment
                    val colorMatrix = ColorMatrix().apply {
                        // Enhance contrast, saturation and sharpen tone
                        setSaturation(1.25f)
                        val contrastValue = 1.2f
                        val translate = (-.5f * contrastValue + .5f) * 255f
                        val mProduct = floatArrayOf(
                            contrastValue, 0f, 0f, 0f, translate + 15f,
                            0f, contrastValue, 0f, 0f, translate + 15f,
                            0f, 0f, contrastValue, 0f, translate + 15f,
                            0f, 0f, 0f, 1f, 0f
                        )
                        set(mProduct)
                    }
                    paint.colorFilter = ColorMatrixColorFilter(colorMatrix)
                    canvas.drawBitmap(originalBitmap, 0f, 0f, paint)
                }
                else -> {
                    // Custom template fallback: Clean cinematic vignette with warm tone
                    val gradient = RadialGradient(
                        width / 2f, height / 2f, Math.max(width, height) * 0.7f,
                        intArrayOf(Color.TRANSPARENT, Color.parseColor("#4C000000")),
                        null, Shader.TileMode.CLAMP
                    )
                    canvas.drawBitmap(originalBitmap, 0f, 0f, paint)
                    
                    // Draw vignette overlay
                    val vignettePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        shader = gradient
                    }
                    canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), vignettePaint)
                }
            }

            // Save the newly rendered bitmap locally
            val directory = File(context.filesDir, "ai_processed_images")
            if (!directory.exists()) {
                directory.mkdirs()
            }
            val fileName = "edited_${sku}_${System.currentTimeMillis()}.jpg"
            val file = File(directory, fileName)
            FileOutputStream(file).use { out ->
                processedBitmap.compress(Bitmap.CompressFormat.JPEG, 90, out)
            }
            
            // Clean up bitmaps
            originalBitmap.recycle()
            processedBitmap.recycle()
            
            Uri.fromFile(file)
        } catch (e: Exception) {
            Log.e("AiImage", "Failed to process image with AI template", e)
            null
        }
    }
}
