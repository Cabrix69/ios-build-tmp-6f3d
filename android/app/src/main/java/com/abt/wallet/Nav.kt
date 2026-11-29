package com.abt.wallet

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

sealed class Route {
    object Tabs : Route()
    data class Tool(val id: String) : Route()
    data class PaymentDetail(val id: String) : Route()
    object TapToPay : Route()
    object Receipts : Route()
    object Plans : Route()
    object Ecosystem : Route()
    object About : Route()
}

object Nav {
    var route by mutableStateOf<Route>(Route.Tabs)
        private set

    private val stack = mutableListOf<Route>()

    val canGoBack: Boolean get() = stack.isNotEmpty()

    fun push(next: Route) {
        stack.add(route)
        route = next
    }

    fun pop(): Boolean {
        if (stack.isEmpty()) return false
        route = stack.removeAt(stack.lastIndex)
        return true
    }

    fun reset(next: Route = Route.Tabs) {
        stack.clear()
        route = next
    }
}
