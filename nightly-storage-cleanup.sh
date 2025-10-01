#!/bin/bash

# Nightly Storage Cleanup Script
# Created: $(date)
# Purpose: Automated cleanup of Docker resources, logs, and system cache

LOG_FILE="/home/cama/storage_cleanup.log"  #you can replace with  your log file path
DATE=$(date '+%Y-%m-%d %H:%M:%S')

# Function to log messages
log_message() {
    echo "[$DATE] $1" >> "$LOG_FILE"
}

# Function to get disk usage
get_disk_usage() {
    df -h / | awk 'NR==2 {print $5}' | sed 's/%//'
}

# Start cleanup
log_message "=== Starting nightly storage cleanup ==="
DISK_BEFORE=$(get_disk_usage)
log_message "Disk usage before cleanup: ${DISK_BEFORE}%"

# Docker cleanup (doesn't need sudo for user's Docker)
log_message "Starting Docker cleanup..."
if command -v docker &> /dev/null; then
    # Get Docker space before cleanup
    DOCKER_BEFORE=$(docker system df --format "table {{.Type}}\t{{.Size}}" | grep "Images" | awk '{print $2}' 2>/dev/null || echo "0B")

    # Clean up Docker resources
    docker system prune -a -f >> "$LOG_FILE" 2>&1
    if [ $? -eq 0 ]; then
        DOCKER_AFTER=$(docker system df --format "table {{.Type}}\t{{.Size}}" | grep "Images" | awk '{print $2}' 2>/dev/null || echo "0B")
        log_message "Docker cleanup completed. Images before: $DOCKER_BEFORE, after: $DOCKER_AFTER"
    else
        log_message "Docker cleanup failed"
    fi
else
    log_message "Docker not found, skipping Docker cleanup"
fi

# Clean user-accessible temporary files older than 7 days
log_message "Cleaning old temporary files in user directories..."
find /tmp -user $(whoami) -type f -atime +7 -delete 2>/dev/null
find /var/tmp -user $(whoami) -type f -atime +7 -delete 2>/dev/null

# Clean user's cache directories
log_message "Cleaning user cache directories..."
if [ -d "$HOME/.cache" ]; then
    find "$HOME/.cache" -type f -atime +7 -delete 2>/dev/null
    log_message "Cleaned user cache directory"
fi

# Clean Docker builder cache specifically
log_message "Cleaning Docker builder cache..."
docker builder prune -f >> "$LOG_FILE" 2>&1

# Clean up any unused Docker volumes (be careful with this)
log_message "Cleaning unused Docker volumes..."
docker volume prune -f >> "$LOG_FILE" 2>&1

# Final disk usage check
DISK_AFTER=$(get_disk_usage)
log_message "Disk usage after cleanup: ${DISK_AFTER}%"
SAVED=$((DISK_BEFORE - DISK_AFTER))
log_message "Space saved: ${SAVED}% of disk"

log_message "=== Nightly storage cleanup completed ==="
log_message ""

# Keep log file manageable (keep last 100 lines)
tail -n 100 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"