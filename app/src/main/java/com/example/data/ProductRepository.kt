package com.example.data

import kotlinx.coroutines.flow.Flow

class ProductRepository(private val database: AppDatabase) {
    val allProducts: Flow<List<Product>> = database.productDao.getAllProducts()
    val productCount: Flow<Int> = database.productDao.getProductCount()

    suspend fun getProductBySku(sku: String): Product? {
        return database.productDao.getProductBySku(sku)
    }

    suspend fun insertProduct(product: Product) {
        database.productDao.insertProduct(product)
    }

    suspend fun updateProduct(product: Product) {
        database.productDao.updateProduct(product)
    }

    suspend fun deleteProduct(product: Product) {
        database.productDao.deleteProduct(product)
    }

    suspend fun deleteProductBySku(sku: String) {
        database.productDao.deleteProductBySku(sku)
    }

    val allTemplates: Flow<List<PromptTemplate>> = database.promptTemplateDao.getAllTemplates()

    suspend fun getTemplateById(id: Int): PromptTemplate? {
        return database.promptTemplateDao.getTemplateById(id)
    }

    suspend fun insertTemplate(template: PromptTemplate) {
        database.promptTemplateDao.insertTemplate(template)
    }

    suspend fun updateTemplate(template: PromptTemplate) {
        database.promptTemplateDao.updateTemplate(template)
    }

    suspend fun deleteTemplate(template: PromptTemplate) {
        database.promptTemplateDao.deleteTemplate(template)
    }

    suspend fun setDefaultTemplate(id: Int) {
        database.promptTemplateDao.clearDefaults()
        database.promptTemplateDao.setDefaultTemplate(id)
    }

    val settingsFlow: Flow<AppSettings?> = database.appSettingsDao.getSettingsFlow()

    suspend fun getSettings(): AppSettings {
        return database.appSettingsDao.getSettings() ?: AppSettings()
    }

    suspend fun saveSettings(settings: AppSettings) {
        database.appSettingsDao.insertOrUpdateSettings(settings)
    }
}
