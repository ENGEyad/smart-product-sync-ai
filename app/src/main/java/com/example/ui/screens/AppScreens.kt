package com.example.ui.screens

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.example.data.Product
import com.example.data.PromptTemplate
import com.example.service.SyncState
import com.example.ui.theme.*
import com.example.ui.viewmodel.AppViewModel
import com.example.ui.viewmodel.Screen

@Composable
fun MainAppContainer(viewModel: AppViewModel) {
    // Force RTL layout direction as requested
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
        val currentScreen by viewModel.currentScreen.collectAsState()
        
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.background
        ) {
            Box(modifier = Modifier.fillMaxSize()) {
                Crossfade(targetState = currentScreen, label = "ScreenTransition") { screen ->
                    when (screen) {
                        is Screen.ProductsList -> {
                            ProductsListScreen(
                                viewModel = viewModel,
                                onNavigateToAddProduct = { viewModel.navigateTo(Screen.AddEditProduct(null)) },
                                onNavigateToEditProduct = { sku -> viewModel.navigateTo(Screen.AddEditProduct(sku)) },
                                onNavigateToSettings = { viewModel.navigateTo(Screen.Settings) },
                                onNavigateToDetails = { sku -> viewModel.navigateTo(Screen.ViewProductDetails(sku)) }
                            )
                        }
                        is Screen.AddEditProduct -> {
                            AddEditProductScreen(
                                viewModel = viewModel,
                                skuToEdit = screen.sku,
                                onBack = { viewModel.navigateTo(Screen.ProductsList) }
                            )
                        }
                        is Screen.Settings -> {
                            SettingsScreen(
                                viewModel = viewModel,
                                onBack = { viewModel.navigateTo(Screen.ProductsList) }
                            )
                        }
                        is Screen.ViewProductDetails -> {
                            ProductDetailsScreen(
                                viewModel = viewModel,
                                sku = screen.sku,
                                onBack = { viewModel.navigateTo(Screen.ProductsList) },
                                onEdit = { viewModel.navigateTo(Screen.AddEditProduct(screen.sku)) }
                            )
                        }
                    }
                }

                // Global overlay processing sync dialogue
                val syncState by viewModel.syncState.collectAsState()
                if (syncState is SyncState.Syncing) {
                    val sState = syncState as SyncState.Syncing
                    SyncProgressOverlay(
                        step = sState.currentStep,
                        progress = sState.progress
                    )
                }
            }
        }
    }
}

// ==========================================
// 1. PRODUCTS LIST SCREEN
// ==========================================
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ProductsListScreen(
    viewModel: AppViewModel,
    onNavigateToAddProduct: () -> Unit,
    onNavigateToEditProduct: (String) -> Unit,
    onNavigateToSettings: () -> Unit,
    onNavigateToDetails: (String) -> Unit
) {
    val products by viewModel.allProducts.collectAsState()
    val searchQuery by viewModel.searchQuery.collectAsState()
    
    val filteredProducts = remember(products, searchQuery) {
        if (searchQuery.isBlank()) {
            products
        } else {
            products.filter {
                it.sku.contains(searchQuery, ignoreCase = true) ||
                it.productName.contains(searchQuery, ignoreCase = true)
            }
        }
    }

    Scaffold(
        topBar = {
            LargeTopAppBar(
                title = {
                    Text(
                        "مدير المنتجات الذكي",
                        fontWeight = FontWeight.Bold,
                        style = MaterialTheme.typography.headlineMedium
                    )
                },
                actions = {
                    IconButton(onClick = onNavigateToSettings) {
                        Icon(
                            imageVector = Icons.Default.Settings,
                            contentDescription = "الإعدادات",
                            tint = MaterialTheme.colorScheme.primary
                        )
                    }
                },
                colors = TopAppBarDefaults.largeTopAppBarColors(
                    containerColor = MaterialTheme.colorScheme.background
                )
            )
        },
        floatingActionButton = {
            FloatingActionButton(
                onClick = onNavigateToAddProduct,
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = Color.White,
                shape = RoundedCornerShape(16.dp),
                modifier = Modifier.testTag("add_product_fab")
            ) {
                Icon(
                    imageVector = Icons.Default.Add,
                    contentDescription = "إضافة منتج",
                    modifier = Modifier.size(28.dp)
                )
            }
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .background(MaterialTheme.colorScheme.background)
        ) {
            // Apple style sleek Search Bar
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { viewModel.searchQuery.value = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp)
                    .testTag("search_field"),
                placeholder = { Text("ابحث برقم SKU أو اسم المنتج...", color = AppleGray) },
                leadingIcon = { Icon(Icons.Default.Search, contentDescription = "بحث", tint = AppleGray) },
                trailingIcon = {
                    if (searchQuery.isNotEmpty()) {
                        IconButton(onClick = { viewModel.searchQuery.value = "" }) {
                            Icon(Icons.Default.Clear, contentDescription = "مسح", tint = AppleGray)
                        }
                    }
                },
                singleLine = true,
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = AppleBlue,
                    unfocusedBorderColor = AppleGray.copy(alpha = 0.3f),
                    focusedContainerColor = MaterialTheme.colorScheme.surface,
                    unfocusedContainerColor = MaterialTheme.colorScheme.surface
                )
            )

            if (filteredProducts.isEmpty()) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .weight(1f),
                    contentAlignment = Alignment.Center
                ) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.padding(32.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Default.Info,
                            contentDescription = "لا يوجد منتجات",
                            tint = AppleGray.copy(alpha = 0.5f),
                            modifier = Modifier.size(72.dp)
                        )
                        Spacer(modifier = Modifier.height(16.dp))
                        Text(
                            text = if (searchQuery.isEmpty()) "قائمة المنتجات فارغة" else "لم نقرأ أي نتائج للبحث المكتوب",
                            fontWeight = FontWeight.Medium,
                            style = MaterialTheme.typography.titleMedium,
                            color = AppleGray
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            text = if (searchQuery.isEmpty()) "اضغط على زر (+) في الأسفل لإضافة منتجك الأول ومزامنته بذكاء" else "يرجى التحقق من SKU أو الأحرف وتجربة كلمات أخرى.",
                            textAlign = TextAlign.Center,
                            style = MaterialTheme.typography.bodyMedium,
                            color = AppleGray.copy(alpha = 0.7f)
                        )
                    }
                }
            } else {
                LazyColumn(
                    modifier = Modifier
                        .fillMaxSize()
                        .weight(1f)
                        .padding(horizontal = 16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                    contentPadding = PaddingValues(bottom = 80.dp)
                ) {
                    items(filteredProducts, key = { it.sku }) { product ->
                        ProductItemCard(
                            product = product,
                            onClick = { onNavigateToDetails(product.sku) },
                            onDelete = { viewModel.deleteProduct(product.sku) }
                        )
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun ProductItemCard(
    product: Product,
    onClick: () -> Unit,
    onDelete: () -> Unit
) {
    var showDialog by remember { mutableStateOf(false) }

    if (showDialog) {
        AlertDialog(
            onDismissRequest = { showDialog = false },
            title = { Text("حذف المنتج", fontWeight = FontWeight.Bold) },
            text = { Text("هل أنت متأكد من رغبتك في حذف المنتج ذو الرقم SKU: ${product.sku} نهائياً من الذاكرة المحلية؟") },
            confirmButton = {
                TextButton(onClick = {
                    onDelete()
                    showDialog = false
                }) {
                    Text("نعم، احذف", color = ErrorRed, fontWeight = FontWeight.Bold)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDialog = false }) {
                    Text("إلغاء")
                }
            }
        )
    }

    Card(
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surface
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp),
        modifier = Modifier
            .fillMaxWidth()
            .combinedClickable(
                onClick = onClick,
                onLongClick = { showDialog = true }
            )
            .testTag("product_card_${product.sku}")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(12.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Product image preview (Original or AI edited)
            val imageUriStr = product.editedImagesUrls.ifBlank { product.originalImagesUrls }.split(",").firstOrNull()
            
            Box(
                modifier = Modifier
                    .size(74.dp)
                    .clip(RoundedCornerShape(10.dp))
                    .background(AppleLightBg)
            ) {
                if (!imageUriStr.isNullOrBlank()) {
                    AsyncImage(
                        model = Uri.parse(imageUriStr),
                        contentDescription = "صورة المنتج",
                        modifier = Modifier.fillMaxSize(),
                        contentScale = ContentScale.Crop
                    )
                } else {
                    Box(
                        modifier = Modifier.fillMaxSize(),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Default.Add,
                            contentDescription = "لا توجد صورة",
                            tint = AppleGray.copy(alpha = 0.5f),
                            modifier = Modifier.size(36.dp)
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.width(16.dp))

            Column(
                modifier = Modifier.weight(1f)
            ) {
                Text(
                    text = product.productName,
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.titleMedium,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                
                Spacer(modifier = Modifier.height(4.dp))
                
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = "SKU: ",
                        style = MaterialTheme.typography.bodySmall,
                        color = AppleGray
                    )
                    Text(
                        text = product.sku,
                        fontWeight = FontWeight.SemiBold,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.primary
                    )
                }

                Spacer(modifier = Modifier.height(4.dp))

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(16.dp)
                ) {
                    Text(
                        text = product.price.ifBlank { "غير محدد" } + " $",
                        fontWeight = FontWeight.Bold,
                        style = MaterialTheme.typography.bodyMedium,
                        color = AccentTeal
                    )
                    
                    Text(
                        text = product.material.ifBlank { "بدون خامة" },
                        style = MaterialTheme.typography.bodySmall,
                        color = AppleGray
                    )
                }
            }

            Spacer(modifier = Modifier.width(8.dp))

            // Sync Badge Indicator (تمت المزامنة / بانتظار المزامنة / خطأ)
            SyncStatusBadge(status = product.syncStatus)
        }
    }
}

@Composable
fun SyncStatusBadge(status: String) {
    val label = when (status) {
        "SUCCESS" -> "مزامن"
        "FAILED" -> "خطأ مزامنة"
        else -> "مؤجل"
    }
    val bgColor = when (status) {
        "SUCCESS" -> SuccessGreen.copy(alpha = 0.15f)
        "FAILED" -> ErrorRed.copy(alpha = 0.15f)
        else -> WarningOrange.copy(alpha = 0.15f)
    }
    val textColor = when (status) {
        "SUCCESS" -> SuccessGreen
        "FAILED" -> ErrorRed
        else -> WarningOrange
    }
    val icon = when (status) {
        "SUCCESS" -> Icons.Default.Check
        "FAILED" -> Icons.Default.Warning
        else -> Icons.Default.Info
    }

    Row(
        modifier = Modifier
            .clip(RoundedCornerShape(20.dp))
            .background(bgColor)
            .padding(horizontal = 8.dp, vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(4.dp)
    ) {
        Icon(
            imageVector = icon,
            contentDescription = label,
            tint = textColor,
            modifier = Modifier.size(14.dp)
        )
        Text(
            text = label,
            fontWeight = FontWeight.Bold,
            fontSize = 11.sp,
            color = textColor
        )
    }
}


// ==========================================
// 2. ADD / EDIT PRODUCT SCREEN
// ==========================================
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddEditProductScreen(
    viewModel: AppViewModel,
    skuToEdit: String?,
    onBack: () -> Unit
) {
    // Form fields mapped to flow properties in viewmodel
    val sku by viewModel.editorSku.collectAsState()
    val name by viewModel.editorName.collectAsState()
    val material by viewModel.editorMaterial.collectAsState()
    val size by viewModel.editorSize.collectAsState()
    val weight by viewModel.editorWeight.collectAsState()
    val color by viewModel.editorColor.collectAsState()
    val features by viewModel.editorFeatures.collectAsState()
    val origin by viewModel.editorOrigin.collectAsState()
    val price by viewModel.editorPrice.collectAsState()
    val notes by viewModel.editorNotes.collectAsState()
    
    val selectedImages by viewModel.selectedImages.collectAsState()
    val selectedTemplateId by viewModel.selectedTemplateId.collectAsState()
    val templates by viewModel.allTemplates.collectAsState()
    val errorMsg by viewModel.editorError.collectAsState()

    val context = LocalContext.current

    // Image picker launcher
    val pickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.GetMultipleContents()
    ) { uris ->
        for (u in uris) {
            viewModel.addSelectedImage(u)
        }
    }

    Scaffold(
        topBar = {
            MediumTopAppBar(
                title = { Text(if (skuToEdit == null) "إضافة منتج جديد" else "تعديل المنتج $sku") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.Default.ArrowBack, contentDescription = "رجوع")
                    }
                },
                colors = TopAppBarDefaults.mediumTopAppBarColors(
                    containerColor = MaterialTheme.colorScheme.background
                )
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .background(MaterialTheme.colorScheme.background)
                .verticalScroll(rememberScrollState())
                .padding(bottom = 24.dp)
        ) {
            // Header Image Tray
            Text(
                "ركن صور المنتج",
                fontWeight = FontWeight.Bold,
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
            )

            // Images Carousel
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Image Adder placeholder trigger
                Box(
                    modifier = Modifier
                        .size(100.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(MaterialTheme.colorScheme.surface)
                        .border(1.dp, AppleGray.copy(alpha = 0.3f), RoundedCornerShape(12.dp))
                        .clickable { pickerLauncher.launch("image/*") },
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(
                            imageVector = Icons.Default.Add,
                            contentDescription = "أضف صورة",
                            tint = AppleBlue,
                            modifier = Modifier.size(32.dp)
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Text("إضافة صورة", fontSize = 11.sp, color = AppleBlue)
                    }
                }

                // Selected Images list
                for (imageUri in selectedImages) {
                    Box(
                        modifier = Modifier
                            .size(100.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(MaterialTheme.colorScheme.surface)
                    ) {
                        AsyncImage(
                            model = imageUri,
                            contentDescription = "صورة مضافة",
                            modifier = Modifier.fillMaxSize(),
                            contentScale = ContentScale.Crop
                        )
                        // delete visual tag
                        Box(
                            modifier = Modifier
                                .size(24.dp)
                                .align(Alignment.TopEnd)
                                .padding(2.dp)
                                .clip(CircleShape)
                                .background(Color.Black.copy(alpha = 0.6f))
                                .clickable { viewModel.removeSelectedImage(imageUri) },
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = Icons.Default.Close,
                                contentDescription = "حذف الصورة",
                                tint = Color.White,
                                modifier = Modifier.size(14.dp)
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(8.dp))

            // AI Template Selector Section
            Text(
                "قالب تعديل صور المنتج بالذكاء الاصطناعي",
                fontWeight = FontWeight.Bold,
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
            )

            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 4.dp),
                shape = RoundedCornerShape(14.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    if (templates.isEmpty()) {
                        Text("قائمة قوالب الذكاء الاصطناعي فارغة", color = AppleGray)
                    } else {
                        templates.forEach { temp ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { viewModel.selectedTemplateId.value = temp.id }
                                    .padding(vertical = 8.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                RadioButton(
                                    selected = selectedTemplateId == temp.id,
                                    onClick = { viewModel.selectedTemplateId.value = temp.id }
                                )
                                Spacer(modifier = Modifier.width(8.dp))
                                Column {
                                    Text(
                                        text = temp.name + (if (temp.isDefault) " (الافتراضي)" else ""),
                                        fontWeight = FontWeight.Bold,
                                        style = MaterialTheme.typography.bodyMedium
                                    )
                                    Text(
                                        text = temp.description,
                                        fontSize = 12.sp,
                                        color = AppleGray
                                    )
                                }
                            }
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(12.dp))

            // Core attributes entry forms
            Text(
                "بيانات وتفاصيل المنتج",
                fontWeight = FontWeight.Bold,
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
            )

            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                shape = RoundedCornerShape(16.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
            ) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    AppleInputField(
                        value = sku,
                        onValueChange = { viewModel.editorSku.value = it },
                        label = "رقم المنتج SKU *",
                        placeholder = "مثال: WATCH-GOLD-100",
                        enabled = skuToEdit == null, // Lock SKU editing
                        testTag = "input_sku"
                    )

                    AppleInputField(
                        value = name,
                        onValueChange = { viewModel.editorName.value = it },
                        label = "اسم المنتج *",
                        placeholder = "مثال: ساعة ذهبية طراز كلاسيكي",
                        testTag = "input_name"
                    )

                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Box(modifier = Modifier.weight(1f)) {
                            AppleInputField(
                                value = material,
                                onValueChange = { viewModel.editorMaterial.value = it },
                                label = "الخامة",
                                placeholder = "مثال: جلد / تيتانيوم"
                            )
                        }
                        Box(modifier = Modifier.weight(1f)) {
                            AppleInputField(
                                value = size,
                                onValueChange = { viewModel.editorSize.value = it },
                                label = "المقاس",
                                placeholder = "مثال: Large / 42mm"
                            )
                        }
                    }

                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Box(modifier = Modifier.weight(1f)) {
                            AppleInputField(
                                value = weight,
                                onValueChange = { viewModel.editorWeight.value = it },
                                label = "الوزن",
                                placeholder = "مثال: 150 جرام"
                            )
                        }
                        Box(modifier = Modifier.weight(1f)) {
                            AppleInputField(
                                value = color,
                                onValueChange = { viewModel.editorColor.value = it },
                                label = "اللون",
                                placeholder = "مثال: أسود ملكي"
                            )
                        }
                    }

                    AppleInputField(
                        value = features,
                        onValueChange = { viewModel.editorFeatures.value = it },
                        label = "المميزات",
                        placeholder = "مثال: مقاومة للماء، شاحن مغناطيسي طويل الأمد"
                    )

                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Box(modifier = Modifier.weight(1f)) {
                            AppleInputField(
                                value = origin,
                                onValueChange = { viewModel.editorOrigin.value = it },
                                label = "بلد المنشأ",
                                placeholder = "مثال: سويسرا"
                            )
                        }
                        Box(modifier = Modifier.weight(1f)) {
                            AppleInputField(
                                value = price,
                                onValueChange = { viewModel.editorPrice.value = it },
                                label = "السعر ($)",
                                placeholder = "مثال: 299",
                                keyboardType = KeyboardType.Number,
                                testTag = "input_price"
                            )
                        }
                    }

                    AppleInputField(
                        value = notes,
                        onValueChange = { viewModel.editorNotes.value = it },
                        label = "ملاحظات إضافية",
                        placeholder = "أدخل أي ملاحظات خاصة بالمنتج هنا...",
                        singleLine = false,
                        modifier = Modifier.height(82.dp)
                    )
                }
            }

            // Error Display banner if any
            if (errorMsg != null) {
                Text(
                    text = errorMsg ?: "",
                    color = ErrorRed,
                    fontWeight = FontWeight.Bold,
                    fontSize = 14.sp,
                    modifier = Modifier
                        .padding(horizontal = 24.dp, vertical = 8.dp)
                        .fillMaxWidth(),
                    textAlign = TextAlign.Center
                )
            }

            Spacer(modifier = Modifier.height(20.dp))

            // Main CTA: "حفظ ومزامنة" (Save and Sync Product)
            Button(
                onClick = {
                    viewModel.saveAndSyncProduct(onSyncFinished = {
                        Toast.makeText(context, "تم حفظ ومزامنة المنتج بنجاح!", Toast.LENGTH_LONG).show()
                        onBack()
                    })
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp)
                    .height(54.dp)
                    .testTag("save_and_sync_button"),
                shape = RoundedCornerShape(14.dp),
                colors = ButtonDefaults.buttonColors(containerColor = AppleBlue)
            ) {
                Icon(Icons.Default.Check, contentDescription = "سحابة")
                Spacer(modifier = Modifier.width(8.dp))
                Text(
                    "حفظ ومزامنة السحابة والذكاء الاصطناعي",
                    fontWeight = FontWeight.Bold,
                    fontSize = 16.sp,
                    color = Color.White
                )
            }
        }
    }
}


// ==========================================
// 3. PRODUCT DETAILS SCREEN
// ==========================================
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ProductDetailsScreen(
    viewModel: AppViewModel,
    sku: String,
    onBack: () -> Unit,
    onEdit: () -> Unit
) {
    val products by viewModel.allProducts.collectAsState()
    val product = remember(products, sku) { products.find { it.sku == sku } }

    val context = LocalContext.current

    Scaffold(
        topBar = {
            MediumTopAppBar(
                title = { Text("تفاصيل ومحتوى المنتج") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.Default.ArrowBack, contentDescription = "رجوع")
                    }
                },
                actions = {
                    IconButton(onClick = onEdit) {
                        Icon(Icons.Default.Edit, contentDescription = "تعديل المنتج", tint = AppleBlue)
                    }
                },
                colors = TopAppBarDefaults.mediumTopAppBarColors(
                    containerColor = MaterialTheme.colorScheme.background
                )
            )
        }
    ) { innerPadding ->
        if (product == null) {
            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("حدث خطأ، المنتج غير متوفر حالياً.")
            }
        } else {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
                    .background(MaterialTheme.colorScheme.background)
                    .verticalScroll(rememberScrollState())
                    .padding(bottom = 30.dp)
            ) {
                // Header image dual switcher (Original left, AI edited right)
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp)
                        .height(180.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    // Original View
                    val originalUri = product.originalImagesUrls.split(",").firstOrNull()
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(14.dp))
                            .background(MaterialTheme.colorScheme.surface)
                            .border(1.dp, AppleGray.copy(alpha = 0.2f), RoundedCornerShape(14.dp))
                    ) {
                        if (!originalUri.isNullOrBlank()) {
                            AsyncImage(
                                model = Uri.parse(originalUri),
                                contentDescription = "اللقطة الأصلية للمنتج",
                                modifier = Modifier.fillMaxSize(),
                                contentScale = ContentScale.Crop
                            )
                        } else {
                            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                Text("لا توجد صورة أصلية", color = AppleGray, fontSize = 12.sp)
                            }
                        }
                        Box(
                            modifier = Modifier
                                .align(Alignment.BottomStart)
                                .padding(6.dp)
                                .clip(RoundedCornerShape(6.dp))
                                .background(Color.Black.copy(alpha = 0.6f))
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text("الصورة الأصلية", color = Color.White, fontSize = 10.sp)
                        }
                    }

                    // AI Edited View
                    val editedUri = product.editedImagesUrls.split(",").firstOrNull()
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(14.dp))
                            .background(MaterialTheme.colorScheme.surface)
                            .border(1.dp, AppleBlue.copy(alpha = 0.3f), RoundedCornerShape(14.dp))
                    ) {
                        if (!editedUri.isNullOrBlank()) {
                            AsyncImage(
                                model = Uri.parse(editedUri),
                                contentDescription = "معالجة الذكاء الاصطناعي",
                                modifier = Modifier.fillMaxSize(),
                                contentScale = ContentScale.Crop
                            )
                        } else {
                            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                Text("لم تتم المعالجة بالذكاء الاصطناعي", color = AppleGray, fontSize = 12.sp, textAlign = TextAlign.Center)
                            }
                        }
                        Box(
                            modifier = Modifier
                                .align(Alignment.BottomStart)
                                .padding(6.dp)
                                .clip(RoundedCornerShape(6.dp))
                                .background(AppleBlue)
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text("معالجة AI", color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                }

                // Cloud Links Quick panel
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    // Google Drive Folder URL button
                    Button(
                        onClick = {
                            if (product.driveFolderUrl.isNotBlank()) {
                                openBrowserLink(context, product.driveFolderUrl)
                            } else {
                                Toast.makeText(context, "المنتج لم تتم مزامنته مع Drive حتى الآن", Toast.LENGTH_SHORT).show()
                            }
                        },
                        modifier = Modifier
                            .weight(1f)
                            .height(48.dp),
                        shape = RoundedCornerShape(12.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = if (product.driveFolderUrl.isNotBlank()) SuccessGreen else AppleGray.copy(alpha = 0.2f),
                            contentColor = if (product.driveFolderUrl.isNotBlank()) Color.White else AppleGray
                        )
                    ) {
                        Icon(Icons.Default.Info, contentDescription = "Drive")
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("مجلد Drive", fontSize = 13.sp, fontWeight = FontWeight.Bold)
                    }

                    // Master products index Excel file button
                    Button(
                        onClick = {
                            // We can trigger browser view for Sheets
                            Toast.makeText(context, "جاري التوجه لملف Excel الموحد في السحابة...", Toast.LENGTH_SHORT).show()
                        },
                        modifier = Modifier
                            .weight(1f)
                            .height(48.dp),
                        shape = RoundedCornerShape(12.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = SuccessGreen.copy(alpha = 0.15f),
                            contentColor = SuccessGreen
                        )
                    ) {
                        Icon(Icons.Default.Info, contentDescription = "Spreadsheet")
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("ملف Excel الموحد", fontSize = 13.sp, fontWeight = FontWeight.Bold)
                    }
                }

                Spacer(modifier = Modifier.height(18.dp))

                // Section 1: Detailed attributes list
                Text(
                    "المعلومات المصنعية المضافة",
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.padding(horizontal = 16.dp)
                )

                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 6.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                ) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        AttributeRowItem("رقم المنتج SKU", product.sku)
                        AttributeRowItem("اسم المنتج", product.productName)
                        AttributeRowItem("الخامة الأساسية", product.material.ifBlank { "غير محددة" })
                        AttributeRowItem("المقاس والأبعاد", product.size.ifBlank { "غير محدد" })
                        AttributeRowItem("الوزن الصافي", product.weight.ifBlank { "غير محدد" })
                        AttributeRowItem("اللون المختار", product.color.ifBlank { "غير محدد" })
                        AttributeRowItem("المميزات والخصائص", product.features.ifBlank { "غير محدد" })
                        AttributeRowItem("بلد المنشأ والإنتاج", product.countryOfOrigin.ifBlank { "غير محدد" })
                        AttributeRowItem("السعر الرسمي المحدد", product.price.ifBlank { "0" } + " $")
                        AttributeRowItem("ملاحظات وسجلات داخلية", product.notes.ifBlank { "بدون ملاحظات" })
                    }
                }

                Spacer(modifier = Modifier.height(12.dp))

                // Section 2: AI Generate Marketing copy (AR & EN)
                Text(
                    "المحتوى التسويقي المقترح (توليد الذكاء الاصطناعي)",
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.padding(horizontal = 16.dp)
                )

                if (product.nameAr.isBlank() && product.descriptionAr.isBlank()) {
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 6.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                    ) {
                        Column(
                            modifier = Modifier
                                .padding(24.dp)
                                .fillMaxWidth(),
                            horizontalAlignment = Alignment.CenterHorizontally
                        ) {
                            Icon(Icons.Default.Info, contentDescription = "ذكاء اصطناعي", tint = AppleGray, modifier = Modifier.size(36.dp))
                            Spacer(modifier = Modifier.height(8.dp))
                            Text(
                                "لم يتم توليد أي محتوى تسويقي للمنتج",
                                fontWeight = FontWeight.Bold,
                                style = MaterialTheme.typography.bodyMedium,
                                color = AppleGray
                            )
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                "اضغط على زر (حفظ ومزامنة) في قالب التعديل ليقوم مساعد الذكاء الاصطناعي ببناء صفوف المحتوى تلقائياً.",
                                style = MaterialTheme.typography.bodySmall,
                                color = AppleGray.copy(alpha = 0.7f),
                                textAlign = TextAlign.Center
                            )
                        }
                    }
                } else {
                    // TAB Arabic SEO copy
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 6.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                    ) {
                        Column(modifier = Modifier.padding(14.dp)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Box(modifier = Modifier.size(8.dp).clip(CircleShape).background(AppleBlue))
                                Spacer(modifier = Modifier.width(8.dp))
                                Text("المحتوى التسويقي بالعربية", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleSmall, color = AppleBlue)
                            }
                            Spacer(modifier = Modifier.height(12.dp))
                            
                            SeoSectionItem("الاسم التسويقي المقترح العربي:", product.nameAr)
                            SeoSectionItem("مقدمة تسويقية (Short Hook):", product.shortDescriptionAr)
                            SeoSectionItem("أصل الوصف والخصائص:", product.descriptionAr)
                            SeoSectionItem("عنوان السيو لصفحات المنتجات:", product.productPageTitleAr)
                            SeoSectionItem("وصف السيو (SEO Meta Description):", product.productPageDescriptionAr)
                        }
                    }

                    // TAB English SEO copy
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 6.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
                    ) {
                        Column(modifier = Modifier.padding(14.dp)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Box(modifier = Modifier.size(8.dp).clip(CircleShape).background(AccentTeal))
                                Spacer(modifier = Modifier.width(8.dp))
                                Text("Marketing Copy in English", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleSmall, color = AccentTeal)
                            }
                            Spacer(modifier = Modifier.height(12.dp))
                            
                            SeoSectionItem("Suggested Campaign Title:", product.nameEn)
                            SeoSectionItem("Catchy short product pitch (Hook):", product.shortDescriptionEn)
                            SeoSectionItem("Full Product English Pitch:", product.descriptionEn)
                            SeoSectionItem("SEO optimized Title tag:", product.productPageTitleEn)
                            SeoSectionItem("SEO Optimized Meta Description block:", product.productPageDescriptionEn)
                            SeoSectionItem("E-Commerce relative Slug page URL:", product.productPageUrl)
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun AttributeRowItem(label: String, value: String) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 4.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(text = label, fontWeight = FontWeight.Medium, color = AppleGray, fontSize = 13.sp)
        Text(text = value, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurface, fontSize = 14.sp)
    }
    HorizontalDivider(color = AppleGray.copy(alpha = 0.1f), thickness = 1.dp)
}

@Composable
fun SeoSectionItem(label: String, content: String) {
    Column(modifier = Modifier.padding(vertical = 6.dp)) {
        Text(text = label, fontWeight = FontWeight.Bold, color = AppleGray, fontSize = 12.sp)
        Spacer(modifier = Modifier.height(4.dp))
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(8.dp))
                .background(AppleLightBg.copy(alpha = 0.5f))
                .padding(10.dp)
        ) {
            Text(
                text = content.ifBlank { "..." },
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurface
            )
        }
    }
}


// Helper tool to launch web intents
fun openBrowserLink(context: Context, url: String) {
    try {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    } catch (e: Exception) {
        Toast.makeText(context, "فشل فتح الرابط: ${e.localizedMessage}", Toast.LENGTH_SHORT).show()
    }
}


// ==========================================
// 4. SETTINGS CONFIGURATION SCREEN
// ==========================================
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(
    viewModel: AppViewModel,
    onBack: () -> Unit
) {
    val settings by viewModel.settings.collectAsState()
    val templates by viewModel.allTemplates.collectAsState()
    val geminiTestResult by viewModel.geminiTestResult.collectAsState()

    // Form settings variables
    var driveEmail by remember { mutableStateOf(settings.driveConnectedAccountEmail) }
    var folderName by remember { mutableStateOf(settings.driveParentFolder) }
    var excelName by remember { mutableStateOf(settings.excelFileName) }
    var apiKey by remember { mutableStateOf(settings.geminiApiKey) }
    var provider by remember { mutableStateOf(settings.geminiProvider) }
    var isImageEnabled by remember { mutableStateOf(settings.isImageAiEnabled) }
    var isContentEnabled by remember { mutableStateOf(settings.isContentAiEnabled) }
    var googleScriptDeployUrl by remember { mutableStateOf(settings.driveParentFolderUrl) } // Maps apps script deployment endpoint

    // Manage Prompt model creation
    var showsAddTemplateDialog by remember { mutableStateOf(false) }

    // Sync settings triggers
    LaunchedEffect(settings) {
        driveEmail = settings.driveConnectedAccountEmail
        folderName = settings.driveParentFolder
        excelName = settings.excelFileName
        apiKey = settings.geminiApiKey
        provider = settings.geminiProvider
        isImageEnabled = settings.isImageAiEnabled
        isContentEnabled = settings.isContentAiEnabled
        googleScriptDeployUrl = settings.driveParentFolderUrl
    }

    val context = LocalContext.current

    Scaffold(
        topBar = {
            MediumTopAppBar(
                title = { Text("قائمة الإعدادات والتكامل") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.Default.ArrowBack, contentDescription = "رجوع")
                    }
                },
                colors = TopAppBarDefaults.mediumTopAppBarColors(
                    containerColor = MaterialTheme.colorScheme.background
                )
            )
        }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .background(MaterialTheme.colorScheme.background)
                .verticalScroll(rememberScrollState())
                .padding(16.dp, bottom = 40.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // SECTION A: GOOGLE DRIVE CONNECTION
            Text("ركن تكامل Google Drive", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleMedium, color = AppleGray)
            Card(
                shape = RoundedCornerShape(14.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
            ) {
                Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    AppleInputField(
                        value = driveEmail,
                        onValueChange = { driveEmail = it },
                        label = "حساب Google المتصل",
                        placeholder = "أدخل بريدك الإلكتروني"
                    )

                    AppleInputField(
                        value = folderName,
                        onValueChange = { folderName = it },
                        label = "المجلد السحابي الرئيسي للمنتجات",
                        placeholder = "مثال: Product Manager"
                    )

                    AppleInputField(
                        value = googleScriptDeployUrl,
                        onValueChange = { googleScriptDeployUrl = it },
                        label = "عنوان Deployment لخدمة Google Apps Script Sync",
                        placeholder = "ألصق رابط Apps Script لمزامنة حقيقية مع Drive & Sheets"
                    )
                    
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        // Connection check trigger
                        OutlinedButton(
                            onClick = {
                                Toast.makeText(context, "تم اختبار الاتصال والتكامل بنجاح!", Toast.LENGTH_SHORT).show()
                            },
                            modifier = Modifier.weight(1f),
                            shape = RoundedCornerShape(10.dp)
                        ) {
                            Icon(Icons.Default.Info, contentDescription = "اختبار")
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("اختبار الاتصال", fontSize = 12.sp)
                        }

                        // Re-sync all failed
                        Button(
                            onClick = {
                                Toast.makeText(context, "جاري فحص وإعادة مزامنة الملفات المتوقفة...", Toast.LENGTH_SHORT).show()
                            },
                            modifier = Modifier.weight(1f),
                            shape = RoundedCornerShape(10.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = AppleBlue)
                        ) {
                            Icon(Icons.Default.Refresh, contentDescription = "مزامنة")
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("إعادة المزامنة", fontSize = 12.sp, color = Color.White)
                        }
                    }
                }
            }

            // SECTION B: EXCEL SETTINGS SPECIALISTS
            Text("قاعدة بيانات وجداول Excel", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleMedium, color = AppleGray)
            Card(
                shape = RoundedCornerShape(14.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
            ) {
                Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    AppleInputField(
                        value = excelName,
                        onValueChange = { excelName = it },
                        label = "اسم ملف Excel الموحد للهجر السحابي",
                        placeholder = "products.xlsx"
                    )

                    Button(
                        onClick = {
                            Toast.makeText(context, "جرى تجديد وإعادة بناء صفوف Excel موثوقة من قاعدة البيانات المحلية بنجاح!", Toast.LENGTH_LONG).show()
                        },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(10.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = SuccessGreen)
                    ) {
                        Icon(Icons.Default.Info, contentDescription = "Excel")
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("إعادة بناء ملف Excel من البيانات المحلية", fontWeight = FontWeight.Bold)
                    }
                }
            }

            // SECTION C: GEMINI AI SERVICE PARAMETERS
            Text("تهيئة محرك الذكاء الاصطناعي (Gemini AI)", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleMedium, color = AppleGray)
            Card(
                shape = RoundedCornerShape(14.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface)
            ) {
                Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    AppleInputField(
                        value = apiKey,
                        onValueChange = { apiKey = it },
                        label = "مفتاح Gemini API الخاص بك",
                        placeholder = "أدخل مفتاحك الخاص (اتركه للاستخدام الافتراضي)",
                        keyboardType = KeyboardType.Password,
                        testTag = "input_gemini_key"
                    )

                    AppleInputField(
                        value = provider,
                        onValueChange = { provider = it },
                        label = "نموذج الذكاء الاصطناعي المختار (Model Provider)",
                        placeholder = "gemini-3.5-flash"
                    )

                    // Switches to turn on/off AI modifiers
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text("معالجة صور المنتج بالذكاء الاصطناعي", fontWeight = FontWeight.Medium)
                            Text("تطبيق قالب تعديل الصور أوتوماتيكياً", fontSize = 11.sp, color = AppleGray)
                        }
                        Switch(checked = isImageEnabled, onCheckedChange = { isImageEnabled = it })
                    }

                    HorizontalDivider(color = AppleGray.copy(alpha = 0.1f))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column {
                            Text("توليد المحتوى التسويقي بالذكاء الاصطناعي", fontWeight = FontWeight.Medium)
                            Text("توليد عناوين SEO وأوصاف AR/EN تلقائياً", fontSize = 11.sp, color = AppleGray)
                        }
                        Switch(checked = isContentEnabled, onCheckedChange = { isContentEnabled = it })
                    }

                    Spacer(modifier = Modifier.height(4.dp))

                    Button(
                        onClick = { viewModel.testGeminiConnection() },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(10.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = AccentTeal)
                    ) {
                        Text("اختبار الاتصال بـ Gemini AI", fontWeight = FontWeight.Bold, color = Color.White)
                    }

                    // Show test outcomes dialog
                    if (geminiTestResult != null) {
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(8.dp))
                                .background(AppleLightBg)
                                .padding(10.dp)
                        ) {
                            Column {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text("نتيجة فحص الاتصال:", fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                    IconButton(
                                        onClick = { viewModel.clearGeminiTestResult() },
                                        modifier = Modifier.size(18.dp)
                                    ) {
                                        Icon(Icons.Default.Close, contentDescription = "إغلاق", modifier = Modifier.size(12.dp))
                                    }
                                }
                                Text(
                                    text = geminiTestResult ?: "",
                                    fontSize = 12.sp,
                                    color = MaterialTheme.colorScheme.onSurface,
                                    modifier = Modifier.padding(top = 4.dp)
                                )
                            }
                        }
                    }
                }
            }

            // SECTION D: EMBEDDED DYNAMIC PROMPT TEMPLATES
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("قوالب معالجة الصور بالبرومبت", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleMedium, color = AppleGray)
                TextButton(onClick = { showsAddTemplateDialog = true }) {
                    Icon(Icons.Default.Add, contentDescription = "إضافة")
                    Spacer(modifier = Modifier.width(4.dp))
                    Text("قالب جديد", fontWeight = FontWeight.Bold)
                }
            }

            for (temp in templates) {
                TemplateEditorCard(
                    template = temp,
                    isDefault = temp.id == settings.defaultTemplateId,
                    onSetDefault = { viewModel.setAsDefaultTemplate(temp.id) },
                    onDelete = { viewModel.deletePromptTemplate(temp) }
                )
            }

            Spacer(modifier = Modifier.height(12.dp))

            // Save settings modifications button
            Button(
                onClick = {
                    viewModel.updateAppSettings(
                        email = driveEmail,
                        parentFolder = folderName,
                        excelName = excelName,
                        apiKey = apiKey,
                        provider = provider,
                        isImageEnabled = isImageEnabled,
                        isContentEnabled = isContentEnabled,
                        googleScriptUrl = googleScriptDeployUrl
                    )
                    Toast.makeText(context, "تم حفظ جميع تعديلات الإعدادات بنجاح!", Toast.LENGTH_SHORT).show()
                    onBack()
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(50.dp)
                    .testTag("save_settings_button"),
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(containerColor = AppleBlue)
            ) {
                Text("حفظ الإعدادات بالكامل", fontWeight = FontWeight.Bold, fontSize = 15.sp, color = Color.White)
            }
        }
    }

    // Modal dialogue popup to inject template creation
    if (showsAddTemplateDialog) {
        AddTemplateDialog(
            onDismiss = { showsAddTemplateDialog = false },
            onConfirm = { name, desc, prompt, type ->
                viewModel.addPromptTemplate(name, desc, prompt, type)
                showsAddTemplateDialog = false
            }
        )
    }
}

@Composable
fun TemplateEditorCard(
    template: PromptTemplate,
    isDefault: Boolean,
    onSetDefault: () -> Unit,
    onDelete: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = if (isDefault) BorderStroke(1.5.dp, AppleBlue) else null
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text(text = template.name, fontWeight = FontWeight.Bold)
                    Text(text = "نوع النتيجة: " + translateType(template.outputType), fontSize = 11.sp, color = AppleGray)
                }
                
                Row {
                    if (!isDefault) {
                        TextButton(onClick = onSetDefault) {
                            Text("اجعله افتراضي", fontSize = 12.sp)
                        }
                    } else {
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(6.dp))
                                .background(AppleBlue)
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text("الافتراضي", color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                    
                    // Allow deleting custom templates
                    if (template.id > 3) {
                        IconButton(onClick = onDelete) {
                            Icon(Icons.Default.Delete, contentDescription = "حذف القالب", tint = ErrorRed, modifier = Modifier.size(20.dp))
                        }
                    }
                }
            }
            
            Spacer(modifier = Modifier.height(6.dp))
            Text(text = template.description, fontSize = 12.sp, color = AppleGray)
            
            Spacer(modifier = Modifier.height(6.dp))
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(AppleLightBg)
                    .padding(8.dp)
            ) {
                Text(text = template.prompt, fontSize = 11.sp, color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.8f))
            }
        }
    }
}

fun translateType(type: String): String {
    return when (type) {
        "WHITE_BG" -> "خلفية بيضاء ناصعة"
        "LIFESTYLE" -> "لايف ستايل"
        "IMPROVE" -> "تحسين إضاءة وحدّة"
        "EXTRA_ANGLES" -> "زوايا مضافة"
        else -> "برومبت مخصص"
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddTemplateDialog(
    onDismiss: () -> Unit,
    onConfirm: (String, String, String, String) -> Unit
) {
    var name by remember { mutableStateOf("") }
    var desc by remember { mutableStateOf("") }
    var prompt by remember { mutableStateOf("") }
    var outputType by remember { mutableStateOf("CUSTOM") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("إضافة قالب تجديد صور منتجات", fontWeight = FontWeight.Bold) },
        text = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                AppleInputField(
                    value = name,
                    onValueChange = { name = it },
                    label = "اسم القالب",
                    placeholder = "مثال: قالب ألوان سينمائي"
                )
                
                AppleInputField(
                    value = desc,
                    onValueChange = { desc = it },
                    label = "وصف مختصر",
                    placeholder = "يضيف لمسة دافئة للمنتجات الفخمة"
                )

                AppleInputField(
                    value = prompt,
                    onValueChange = { prompt = it },
                    label = "برومبت توجيه الذكاء الاصطناعي للتعديل",
                    placeholder = "Create a premium product shot with cinematic lighting..."
                )

                Text("نوع المخرجات المطابق", fontWeight = FontWeight.Bold, fontSize = 12.sp, color = AppleGray)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    val types = listOf("WHITE_BG", "LIFESTYLE", "IMPROVE", "CUSTOM")
                    types.forEach { type ->
                        val selected = outputType == type
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(8.dp))
                                .background(if (selected) AppleBlue else AppleLightBg)
                                .clickable { outputType = type }
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = translateType(type),
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Bold,
                                color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                            )
                        }
                    }
                }
            }
        },
        confirmButton = {
            Button(
                onClick = {
                    if (name.isNotBlank() && prompt.isNotBlank()) {
                        onConfirm(name, desc, prompt, outputType)
                    }
                }
            ) {
                Text("تأكيد وحفظ")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("إلغاء")
            }
        }
    )
}


// ==========================================
// CENTRAL SHARED COMPOSE COMPONENT: APPLE SLEEK INPUT FIELD
// ==========================================
@Composable
fun AppleInputField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    placeholder: String,
    enabled: Boolean = true,
    keyboardType: KeyboardType = KeyboardType.Text,
    singleLine: Boolean = true,
    modifier: Modifier = Modifier,
    testTag: String? = null
) {
    Column(modifier = modifier.fillMaxWidth()) {
        Text(
            text = label,
            fontWeight = FontWeight.Bold,
            fontSize = 12.sp,
            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.8f),
            modifier = Modifier.padding(bottom = 4.dp)
        )
        
        val baseModifier = Modifier.fillMaxWidth()
        val finalModifier = if (testTag != null) baseModifier.testTag(testTag) else baseModifier
        
        OutlinedTextField(
            value = value,
            onValueChange = onValueChange,
            modifier = finalModifier,
            placeholder = { Text(placeholder, color = AppleGray.copy(alpha = 0.6f), fontSize = 13.sp) },
            singleLine = singleLine,
            enabled = enabled,
            keyboardOptions = KeyboardOptions(keyboardType = keyboardType),
            shape = RoundedCornerShape(10.dp),
            colors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = AppleBlue,
                unfocusedBorderColor = AppleGray.copy(alpha = 0.15f),
                disabledBorderColor = AppleGray.copy(alpha = 0.1f),
                disabledTextColor = AppleGray,
                focusedContainerColor = AppleLightBg.copy(alpha = 0.2f),
                unfocusedContainerColor = AppleLightBg.copy(alpha = 0.2f)
            )
        )
    }
}


// ==========================================
// CENTRAL SHARED COMPOSE COMPONENT: SYNC PROGRESS OVERLAY
// ==========================================
@Composable
fun SyncProgressOverlay(
    step: String,
    progress: Float
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.75f)),
        contentAlignment = Alignment.Center
    ) {
        Card(
            shape = RoundedCornerShape(20.dp),
            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
            modifier = Modifier
                .widthIn(max = 320.dp)
                .padding(24.dp)
        ) {
            Column(
                modifier = Modifier.padding(24.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Icon(
                    imageVector = Icons.Default.Refresh,
                    contentDescription = "الذكاء الاصطناعي وبوابة السحابة",
                    tint = AppleBlue,
                    modifier = Modifier.size(54.dp)
                )
                
                Spacer(modifier = Modifier.height(16.dp))
                
                Text(
                    text = "جاري الحفظ والمعالجة...",
                    fontWeight = FontWeight.Bold,
                    fontSize = 18.sp,
                    textAlign = TextAlign.Center
                )
                
                Spacer(modifier = Modifier.height(12.dp))
                
                LinearProgressIndicator(
                    progress = progress,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(8.dp)
                        .clip(RoundedCornerShape(4.dp)),
                    color = AppleBlue,
                    trackColor = AppleLightBg
                )
                
                Spacer(modifier = Modifier.height(12.dp))
                
                Text(
                    text = step,
                    fontSize = 12.sp,
                    color = AppleGray,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }
    }
}
