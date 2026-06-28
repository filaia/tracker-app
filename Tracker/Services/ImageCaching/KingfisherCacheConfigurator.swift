//
//  KingfisherCacheConfigurator.swift
//  Tracker
//
//  Created by Philip Zakharov on 21.05.2026.
//

import Kingfisher

struct KingfisherCacheConfigurator {
    static func configureDefaultCache() {
        let cache = ImageCache.default
        cache.memoryStorage.config.totalCostLimit = 150 * 1024 * 1024
        cache.memoryStorage.config.countLimit = 150
        cache.memoryStorage.config.expiration = .seconds(600)
        cache.diskStorage.config.sizeLimit = 500 * 1024 * 1024
        cache.diskStorage.config.expiration = .days(7)
    }
}
