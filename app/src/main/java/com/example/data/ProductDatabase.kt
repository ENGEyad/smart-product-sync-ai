package com.example.data

import android.content.Context
import androidx.room.*
import androidx.sqlite.db.SupportSQLiteDatabase
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.launch

// === 1. Product Entity ===
@Entity(tableName = "products")
data class Product(
    @PrimaryKey val sku: String,
    val productName: String,
    val material: String,
    val size: String,
    val weight: String,
    val color: String,
    val features: String,
    val countryOfOrigin: String,
    val price: String,
    val notes: String = "",
    val driveFolderUrl: String = "",
    val originalImagesUrls: String = "", // Comma-separated or semicolons-separated local URIs
    val editedImagesUrls: String = "",   // Comma-separated or semicolons-separated URIs
    // Marketing Generated Content (AI)
    val nameAr: String = "",
    val nameEn: String = "",
    val descriptionAr: String = "",
    val descriptionEn: String = "",
    val shortDescriptionAr: String = "",
    val shortDescriptionEn: String = "",
    val productPageTitleAr: String = "",
    val productPageTitleEn: String = "",
    val productPageDescriptionAr: String = "",
    val productPageDescriptionEn: String = "",
    val productPageUrl: String = "",
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis(),
    val syncStatus: String = "PENDING" // PENDING, SUCCESS, FAILED
)

// === 2. Prompt Template Entity ===
@Entity(tableName = "prompt_templates")
data class PromptTemplate(
    @PrimaryKey(autoGenerate = true) val id: Int = 0,
    val name: String,
    val description: String,
    val prompt: String,
    val outputType: String, // WHITE_BG, LIFESTYLE, IMPROVE, CUSTOM
    val isDefault: Boolean = false
)

// === 3. Application Settings Entity ===
@Entity(tableName = "app_settings")
data class AppSettings(
    @PrimaryKey val id: Int = 1,
    val driveConnectedAccountEmail: String = "eyadmufleh1@gmail.com",
    val driveParentFolder: String = "Product Manager",
    val driveParentFolderUrl: String = "https://drive.google.com/drive/folders/default_root_id",
    val excelFileName: String = "products.xlsx",
    val excelFileUrl: String = "https://drive.google.com/open?id=excel_file_id",
    val geminiApiKey: String = "",
    val geminiProvider: String = "gemini-3.5-flash",
    val isImageAiEnabled: Boolean = true,
    val isContentAiEnabled: Boolean = true,
    val defaultTemplateId: Int = 1
)

// === 4. DAOs ===
@Dao
interface ProductDao {
    @Query("SELECT * FROM products ORDER BY updatedAt DESC")
    fun getAllProducts(): Flow<List<Product>>

    @Query("SELECT * FROM products WHERE sku = :sku LIMIT 1")
    suspend fun getProductBySku(sku: String): Product?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertProduct(product: Product)

    @Update
    suspend fun updateProduct(product: Product)

    @Delete
    suspend fun deleteProduct(product: Product)

    @Query("DELETE FROM products WHERE sku = :sku")
    suspend fun deleteProductBySku(sku: String)

    @Query("SELECT COUNT(*) FROM products")
    fun getProductCount(): Flow<Int>
}

@Dao
interface PromptTemplateDao {
    @Query("SELECT * FROM prompt_templates ORDER BY id ASC")
    fun getAllTemplates(): Flow<List<PromptTemplate>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertTemplate(template: PromptTemplate)

    @Update
    suspend fun updateTemplate(template: PromptTemplate)

    @Delete
    suspend fun deleteTemplate(template: PromptTemplate)

    @Query("SELECT * FROM prompt_templates WHERE id = :id LIMIT 1")
    suspend fun getTemplateById(id: Int): PromptTemplate?

    @Query("UPDATE prompt_templates SET isDefault = 0")
    suspend fun clearDefaults()

    @Query("UPDATE prompt_templates SET isDefault = 1 WHERE id = :id")
    suspend fun setDefaultTemplate(id: Int)
}

@Dao
interface AppSettingsDao {
    @Query("SELECT * FROM app_settings WHERE id = 1 LIMIT 1")
    fun getSettingsFlow(): Flow<AppSettings?>

    @Query("SELECT * FROM app_settings WHERE id = 1 LIMIT 1")
    suspend fun getSettings(): AppSettings?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertOrUpdateSettings(settings: AppSettings)
}

// === 5. Room Database ===
@Database(
    entities = [Product::class, PromptTemplate::class, AppSettings::class],
    version = 1,
    exportSchema = false
)
abstract class AppDatabase : RoomDatabase() {
    abstract val productDao: ProductDao
    abstract val promptTemplateDao: PromptTemplateDao
    abstract val appSettingsDao: AppSettingsDao

    companion object {
        @Volatile
        private var INSTANCE: AppDatabase? = null

        fun getDatabase(context: Context, scope: CoroutineScope): AppDatabase {
            return INSTANCE ?: synchronized(this) {
                val instance = Room.databaseBuilder(
                    context.applicationContext,
                    AppDatabase::class.java,
                    "product_manager_database"
                )
                .addCallback(DatabaseCallback(scope))
                .build()
                INSTANCE = instance
                instance
            }
        }
    }

    private class DatabaseCallback(
        private val scope: CoroutineScope
    ) : RoomDatabase.Callback() {
        override fun onCreate(db: SupportSQLiteDatabase) {
            super.onCreate(db)
            INSTANCE?.let { database ->
                scope.launch(Dispatchers.IO) {
                    // Populate default configurations and templates
                    populateDefaults(database)
                }
            }
        }

        private suspend fun populateDefaults(database: AppDatabase) {
            // Default App Settings
            database.appSettingsDao.insertOrUpdateSettings(AppSettings())

            // Default Prompt Templates
            val templates = listOf(
                PromptTemplate(
                    id = 1,
                    name = "خلفية بيضاء ناصعة",
                    description = "تحسين المنتج ووضعه على خلفية بيضاء ناصعة ومثالية للمتاجر.",
                    prompt = "Create a clean e-commerce product photo with a pure bright white background. Keep the product accurate, sharp, centered, and realistic. Improve lighting and remove shadows or distractions.",
                    outputType = "WHITE_BG",
                    isDefault = true
                ),
                PromptTemplate(
                    id = 2,
                    name = "صورة لايف ستايل",
                    description = "إظهار المنتج في بيئة واقعية ومميزة مناسبة للتسويق.",
                    prompt = "Create a realistic lifestyle product image suitable for online marketing. Place the product in a clean premium environment that matches its category. Keep the product accurate and visually appealing.",
                    outputType = "LIFESTYLE",
                    isDefault = false
                ),
                PromptTemplate(
                    id = 3,
                    name = "تحسين الإضاءة والحدة",
                    description = "تعديل ألوان وإضاءة وحجم المنتج من دون تغيير الخلفية.",
                    prompt = "Enhance the product photo quality. Improve lighting, crispness, contrast, and clarity while keeping the original object and background as realistic as possible.",
                    outputType = "IMPROVE",
                    isDefault = false
                )
            )
            for (t in templates) {
                database.promptTemplateDao.insertTemplate(t)
            }
        }
    }
}
