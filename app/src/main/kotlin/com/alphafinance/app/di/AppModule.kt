package com.alphafinance.app.di

import android.content.Context
import com.alphafinance.core.database.AlphaFinanceDao
import com.alphafinance.core.database.AlphaFinanceDatabase
import com.alphafinance.core.security.SecurePrefsStore
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object AppModule {

    @Provides
    @Singleton
    fun provideDatabase(@ApplicationContext context: Context): AlphaFinanceDatabase =
        AlphaFinanceDatabase.create(context)

    @Provides
    @Singleton
    fun provideDao(db: AlphaFinanceDatabase): AlphaFinanceDao = db.dao()

    @Provides
    @Singleton
    fun providePrefsStore(@ApplicationContext context: Context): SecurePrefsStore =
        SecurePrefsStore(context)
}
