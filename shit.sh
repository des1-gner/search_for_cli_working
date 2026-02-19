#!/bin/bash
# fixed_binary_search.sh

echo "Fixed binary search for delete-training-job in AWS CLI v2"
echo ""

declare -a all_versions=(
    "2.30.0"
    "2.30.1"
    "2.30.2"
    "2.30.3"
    "2.30.4"
    "2.30.5"
    "2.30.6"
    "2.30.7"
    "2.31.0"
    "2.31.1"
    "2.31.2"
    "2.31.3"
    "2.31.4"
    "2.31.5"
    "2.32.0"
    "2.32.1"
    "2.32.2"
    "2.32.3"
    "2.33.0"
)

test_version() {
    local ver=$1
    echo "  Testing AWS CLI v$ver..."
    
    if ! docker manifest inspect amazon/aws-cli:$ver > /dev/null 2>&1; then
        echo "    ⚠ Image not available"
        return 2
    fi
    
    docker pull amazon/aws-cli:$ver > /dev/null 2>&1
    
    # Run the command and capture output
    result=$(docker run --rm amazon/aws-cli:$ver sagemaker delete-training-job help 2>&1)
    exit_code=$?
    
    # Debug: show what we got
    echo "    Exit code: $exit_code"
    echo "    First line: $(echo "$result" | head -1)"
    
    # Check if command exists - look for the NAME section which indicates success
    if echo "$result" | grep -q "^NAME" || echo "$result" | grep -q "delete-training-job - Deletes"; then
        echo "    ✓ HAS delete-training-job"
        return 0
    elif echo "$result" | grep -q "Invalid choice"; then
        echo "    ✗ DOES NOT HAVE delete-training-job"
        return 1
    else
        echo "    ❓ Uncertain result, showing output:"
        echo "$result" | head -5
        return 1
    fi
}

# Binary search
left=0
right=$((${#all_versions[@]} - 1))
first_with_index=-1

echo "Starting binary search on ${#all_versions[@]} versions..."
echo ""

iteration=0
while [ $left -le $right ]; do
    ((iteration++))
    mid=$(( (left + right) / 2 ))
    ver=${all_versions[$mid]}
    
    echo "=== Iteration $iteration: index $mid (${all_versions[$mid]}) ==="
    
    test_version "$ver"
    result=$?
    
    if [ $result -eq 2 ]; then
        left=$((mid + 1))
    elif [ $result -eq 0 ]; then
        echo "  → Found! Searching earlier versions..."
        first_with_index=$mid
        right=$((mid - 1))
    else
        echo "  → Not found. Searching later versions..."
        left=$((mid + 1))
    fi
    echo ""
done

echo "════════════════════════════════════════════════"
if [ $first_with_index -ge 0 ]; then
    first_with=${all_versions[$first_with_index]}
    if [ $first_with_index -gt 0 ]; then
        last_without=${all_versions[$((first_with_index - 1))]}
        echo "Last version WITHOUT: AWS CLI v$last_without"
    fi
    echo "First version WITH:   AWS CLI v$first_with"
else
    echo "Not found in range"
fi
