#!/bin/bash

# Storage Status Report Script
# Quick overview of disk usage, Docker resources, and top space consumers

echo "================================================================="
echo "📊 STORAGE STATUS REPORT - $(date '+%Y-%m-%d %H:%M:%S')"
echo "================================================================="

# Get main filesystem usage
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
DISK_USED=$(df -h / | awk 'NR==2 {print $3}')
DISK_AVAIL=$(df -h / | awk 'NR==2 {print $4}')
DISK_TOTAL=$(df -h / | awk 'NR==2 {print $2}')

# Determine status color/emoji
if [ "$DISK_USAGE" -ge 90 ]; then
    STATUS="🔴 CRITICAL"
elif [ "$DISK_USAGE" -ge 80 ]; then
    STATUS="🟠 WARNING"
elif [ "$DISK_USAGE" -ge 70 ]; then
    STATUS="🟡 CAUTION"
else
    STATUS="🟢 HEALTHY"
fi

echo ""
echo "💾 MAIN FILESYSTEM:"
echo "   Usage: ${DISK_USAGE}% (${DISK_USED} used / ${DISK_TOTAL} total)"
echo "   Available: ${DISK_AVAIL} free"
echo "   Status: ${STATUS}"

echo ""
echo "🐳 DOCKER RESOURCES:"
if command -v docker &> /dev/null; then
    # Get Docker info
    DOCKER_IMAGES_SIZE=$(docker system df --format "table {{.Type}}\t{{.Size}}" | grep "Images" | awk '{print $2}' 2>/dev/null || echo "0B")
    DOCKER_CONTAINERS=$(docker ps -q | wc -l 2>/dev/null || echo "0")
    DOCKER_CACHE_SIZE=$(docker system df --format "table {{.Type}}\t{{.Size}}" | grep "Build Cache" | awk '{print $3}' 2>/dev/null || echo "0B")
    DOCKER_RECLAIMABLE=$(docker system df --format "table {{.Type}}\t{{.Reclaimable}}" | grep -E "(Images|Build Cache)" | awk '{sum+=$2} END {print sum "B"}' 2>/dev/null || echo "0B")

    echo "   Images: ${DOCKER_IMAGES_SIZE}"
    echo "   Running containers: ${DOCKER_CONTAINERS}"
    echo "   Build cache: ${DOCKER_CACHE_SIZE}"
    echo "   Reclaimable space: ${DOCKER_RECLAIMABLE}"
else
    echo "   Docker not found"
fi

echo ""
echo "📁 TOP SPACE CONSUMERS (Your Home Directory):"
du -sh /home/cama/* /home/cama/.* 2>/dev/null | sort -hr | head -5 | while read size path; do
    echo "   $size  $(basename "$path")"
done

echo ""
echo "🧹 CLEANUP AUTOMATION:"
if crontab -l 2>/dev/null | grep -q "nightly_storage_cleanup.sh"; then
    echo "   ✅ Nightly cleanup: ACTIVE (runs at 2:00 AM)"
else
    echo "   ❌ Nightly cleanup: NOT CONFIGURED"
fi

if [ -f "/home/cama/storage_cleanup.log" ]; then
    LAST_CLEANUP=$(tail -n 20 /home/cama/storage_cleanup.log | grep "Starting nightly storage cleanup" | tail -1 | cut -d']' -f1 | cut -d'[' -f2)
    if [ -n "$LAST_CLEANUP" ]; then
        echo "   Last cleanup: $LAST_CLEANUP"
    else
        echo "   Last cleanup: No recent cleanup found"
    fi
else
    echo "   Last cleanup: No log file found"
fi

echo ""
echo "💡 QUICK ACTIONS:"
if [ "$DISK_USAGE" -ge 80 ]; then
    echo "   🚨 Consider running: docker system prune -a -f"
    echo "   🚨 Or run your nightly cleanup manually: ~/nightly_storage_cleanup.sh"
elif [ "$DOCKER_CACHE_SIZE" != "0B" ] && [ "$DOCKER_CACHE_SIZE" != "" ]; then
    echo "   💾 Docker build cache can be cleared: docker builder prune -f"
else
    echo "   ✅ Storage looks good! No immediate action needed."
fi

echo ""
echo "================================================================="