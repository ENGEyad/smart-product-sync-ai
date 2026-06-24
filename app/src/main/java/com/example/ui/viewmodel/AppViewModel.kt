package com.example.ui.viewmodel

import com.example.BuildConfig
import android.app.Application
import android.content.Context
import android.net.Uri
import android.util.Log
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.*
import com.example.service.*
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch

class AppViewModel(application: Application) : AndroidViewModel(application) {

    private val context: Context get() = getApplication()

    // --- Database initialization ---
    private val database = AppDatabase.getDatabase(context, viewModelScope)
    private val repository = ProductRepository(database)

    // --- AI & Sync Services ---
    private val aiContentService = AiContentService()
    private val aiImageService = AiImageService()
    val syncService = SyncService(context, repository, aiContentService, aiImageService)

    // --- State Observables ---
    val allProducts: StateFlow<List<Product>> = repository.allProducts
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    val allTemplates: StateFlow<List<PromptTemplate>> = repository.allTemplates
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    val settings: StateFlow<AppSettings> = repository.settingsFlow
        .map { it ?: AppSettings() }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), AppSettings())

    val syncState: StateFlow<SyncState> = syncService.syncState

    // --- Screen States & Navigation Helper ---
    // Simple, solid screen switching state
    var currentScreen = MutableStateFlow<Screen>(Screen.ProductsList)
        private set

    // --- Active Editor State ---
    val editorSku = MutableStateFlow("")
    val editorName = MutableStateFlow("")
    val editorMaterial = MutableStateFlow("")
    val editorSize = MutableStateFlow("")
    val editorWeight = MutableStateFlow("")
    val editorColor = MutableStateFlow("")
    val editorFeatures = MutableStateFlow("")
    val editorOrigin = MutableStateFlow("")
    val editorPrice = MutableStateFlow("")
    val editorNotes = MutableStateFlow("")
    
    // Original images chosen from Gallery/Camera
    val selectedImages = MutableStateFlow<List<Uri>>(emptyList())
    // AI enhanced images preview
    val aiProcessedImages = MutableStateFlow<List<Uri>>(emptyList())
    // Selected template (id)
    val selectedTemplateId = MutableStateFlow(1)

    // Validation state
    val editorError = MutableStateFlow<String?>(null)

    // Search query
    val searchQuery = MutableStateFlow("")

    init {
        // Enforce settings entry
        viewModelScope.launch(Dispatchers.IO) {
            val s = repository.getSettings()
            selectedTemplateId.value = s.defaultTemplateId
        }
    }

    // Navigation trigger
    fun navigateTo(screen: Screen) {
        currentScreen.value = screen
        if (screen is Screen.AddEditProduct) {
            syncService.resetState()
            val skuVal = screen.sku
            if (skuVal != null) {
                // Populate editor with existing values
                viewModelScope.launch(Dispatchers.IO) {
                    val p = repository.getProductBySku(skuVal)
                    if (p != null) {
                        editorSku.value = p.sku
                        editorName.value = p.productName
                        editorMaterial.value = p.material
                        editorSize.value = p.size
                        editorWeight.value = p.weight
                        editorColor.value = p.color
                        editorFeatures.value = p.features
                        editorOrigin.value = p.countryOfOrigin
                        editorPrice.value = p.price
                        editorNotes.value = p.notes
                        
                        selectedImages.value = if (p.originalImagesUrls.isNotBlank()) {
                            p.originalImagesUrls.split(",").map { Uri.parse(it) }
                        } else emptyList()

                        aiProcessedImages.value = if (p.editedImagesUrls.isNotBlank()) {
                            p.editedImagesUrls.split(",").map { Uri.parse(it) }
                        } else emptyList()
                        
                        editorError.value = null
                    }
                }
            } else {
                // Clear editor for new product
                editorSku.value = ""
                editorName.value = ""
                editorMaterial.value = ""
                editorSize.value = ""
                editorWeight.value = ""
                editorColor.value = ""
                editorFeatures.value = ""
                editorOrigin.value = ""
                editorPrice.value = ""
                editorNotes.value = ""
                selectedImages.value = emptyList()
                aiProcessedImages.value = emptyList()
                editorError.value = null
            }
        }
    }

    // Add Image to selected list
    fun addSelectedImage(uri: Uri) {
        selectedImages.value = selectedImages.value + uri
    }

    // Remove Image from selection
    fun removeSelectedImage(uri: Uri) {
        selectedImages.value = selectedImages.value - uri
    }

    // Save and trigger Cloud Sync
    fun saveAndSyncProduct(onSyncFinished: () -> Unit) {
        val sku = editorSku.value.trim()
        val name = editorName.value.trim()
        
        if (sku.isBlank()) {
            editorError.value = "يجب إدخال رقم المنتج SKU أولاً"
            return
        }
        if (name.isBlank()) {
            editorError.value = "يجب إدخال اسم المنتج"
            return
        }
        
        editorError.value = null

        viewModelScope.launch(Dispatchers.IO) {
            // First step: Save locally in database with PENDING status
            val originalImagesStr = selectedImages.value.joinToString(",") { it.toString() }
            val editedImagesStr = aiProcessedImages.value.joinToString(",") { it.toString() }

            // Check if existing product to preserve generated content
            val existing = repository.getProductBySku(sku)

            val p = Product(
                sku = sku,
                productName = name,
                material = editorMaterial.value,
                size = editorSize.value,
                weight = editorWeight.value,
                color = editorColor.value,
                features = editorFeatures.value,
                countryOfOrigin = editorOrigin.value,
                price = editorPrice.value,
                notes = editorNotes.value,
                originalImagesUrls = originalImagesStr,
                editedImagesUrls = editedImagesStr,
                nameAr = existing?.nameAr ?: "",
                nameEn = existing?.nameEn ?: "",
                descriptionAr = existing?.descriptionAr ?: "",
                descriptionEn = existing?.descriptionEn ?: "",
                shortDescriptionAr = existing?.shortDescriptionAr ?: "",
                shortDescriptionEn = existing?.shortDescriptionEn ?: "",
                productPageTitleAr = existing?.productPageTitleAr ?: "",
                productPageTitleEn = existing?.productPageTitleEn ?: "",
                productPageDescriptionAr = existing?.productPageDescriptionAr ?: "",
                productPageDescriptionEn = existing?.productPageDescriptionEn ?: "",
                productPageUrl = existing?.productPageUrl ?: "",
                driveFolderUrl = existing?.driveFolderUrl ?: "",
                syncStatus = "PENDING",
                updatedAt = System.currentTimeMillis()
            )

            repository.insertProduct(p)

            // Second step: Trigger Cloud Services and AI modifiers
            val result = syncService.syncProductToCloud(sku, selectedTemplateId.value)
            
            // Clean editor state on Success to return home safely
            if (result is SyncState.Success) {
                launch(Dispatchers.Main) {
                    onSyncFinished()
                }
            }
        }
    }

    // Delete single product
    fun deleteProduct(sku: String) {
        viewModelScope.launch(Dispatchers.IO) {
            repository.deleteProductBySku(sku)
        }
    }

    // --- Save Core settings Configurations ---
    fun updateAppSettings(
        email: String,
        parentFolder: String,
        excelName: String,
        apiKey: String,
        provider: String,
        isImageEnabled: Boolean,
        isContentEnabled: Boolean,
        googleScriptUrl: String = ""
    ) {
        viewModelScope.launch(Dispatchers.IO) {
            val current = repository.getSettings()
            val updated = current.copy(
                driveConnectedAccountEmail = email,
                driveParentFolder = parentFolder,
                excelFileName = excelName,
                geminiApiKey = apiKey,
                geminiProvider = provider,
                isImageAiEnabled = isImageEnabled,
                isContentAiEnabled = isContentEnabled,
                driveParentFolderUrl = googleScriptUrl // We map AppScript endpoint inside parentFolderUrl
            )
            repository.saveSettings(updated)
        }
    }

    // Run connection test for Gemini AI API
    val geminiTestResult = MutableStateFlow<String?>(null)
    fun testGeminiConnection() {
        geminiTestResult.value = "جاري التحقق من الاتصال..."
        viewModelScope.launch(Dispatchers.IO) {
            val s = repository.getSettings()
            val resolvedKey = if (s.geminiApiKey.isNotBlank()) s.geminiApiKey else BuildConfig.GEMINI_API_KEY
            if (resolvedKey.isBlank() || resolvedKey == "MY_GEMINI_API_KEY") {
                geminiTestResult.value = "خطأ: الرجاء تقديم مفتاح API صالح أولاً."
                return@launch
            }
            // Rapid simple model call to verify API Key authentication
            val res = aiContentService.generateMarketingContent(
                sku = "test",
                name = "حذاء ذكي",
                material = "جلد طبيعي",
                size = "42",
                weight = "300g",
                color = "أسود",
                features = "مريح ومقاوم للمياه",
                origin = "إيطاليا",
                price = "100$",
                notes = "تجربة اتصال مفتاح API",
                customApiKey = resolvedKey,
                modelName = s.geminiProvider
            )
            if (res is MarketingContentResult.Success) {
                geminiTestResult.value = "تم الاتصال بنجاح! نجح الذكاء الاصطناعي في إعداد المحتوى المعياري."
            } else if (res is MarketingContentResult.Error) {
                geminiTestResult.value = "فشل الاتصال: ${res.message}"
            }
        }
    }

    // Clear connection test response
    fun clearGeminiTestResult() {
        geminiTestResult.value = null
    }

    // --- Manage Prompt templates ---
    fun addPromptTemplate(name: String, description: String, prompt: String, outputType: String) {
        viewModelScope.launch(Dispatchers.IO) {
            val template = PromptTemplate(
                name = name,
                description = description,
                prompt = prompt,
                outputType = outputType,
                isDefault = false
            )
            repository.insertTemplate(template)
        }
    }

    fun updatePromptTemplate(id: Int, name: String, description: String, prompt: String, outputType: String) {
        viewModelScope.launch(Dispatchers.IO) {
            val template = PromptTemplate(
                id = id,
                name = name,
                description = description,
                prompt = prompt,
                outputType = outputType,
                isDefault = false
            )
            repository.insertTemplate(template)
        }
    }

    fun deletePromptTemplate(template: PromptTemplate) {
        viewModelScope.launch(Dispatchers.IO) {
            repository.deleteTemplate(template)
        }
    }

    fun setAsDefaultTemplate(id: Int) {
        viewModelScope.launch(Dispatchers.IO) {
            repository.setDefaultTemplate(id)
            selectedTemplateId.value = id
        }
    }
}

// === Navigation Screens Representation ===
sealed class Screen {
    object ProductsList : Screen()
    data class AddEditProduct(val sku: String? = null) : Screen()
    object Settings : Screen()
    data class ViewProductDetails(val sku: String) : Screen()
}
