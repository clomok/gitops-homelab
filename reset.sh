#!/bin/bash

# Interactive Factory Reset Script

# 1. Gather all directories that look like stacks (contain a 'compose.yaml')
# We look in both 'infra' and 'apps'
echo "🔍 Scanning for stacks..."
options=($(find infra apps -name "compose.yaml" | xargs -n1 dirname | sort))

if [ ${#options[@]} -eq 0 ]; then
    echo "❌ No stacks found!"
    exit 1
fi

PS3="🔥 Select a stack to FACTORY RESET (Enter number): "

select stack in "${options[@]}" "Quit"; do
    case $stack in
        "Quit")
            echo "Exiting..."
            break
            ;;
        *)
            if [ -n "$stack" ]; then
                echo ""
                echo "⚠️  WARNING: You are about to DESTROY data for: $stack"
                echo "   Target: $stack/data/*"
                read -p "❓ Are you sure? (y/N): " confirm
                
                if [[ "$confirm" =~ ^[Yy]$ ]]; then
                    echo "🛑 Stopping container first..."
                    docker compose -f "$stack/compose.yaml" down

                    echo "🧹 Wiping data..."
                    # Delete files inside data/ but PRESERVE .gitkeep
                    find "$stack/data" -mindepth 1 -not -name ".gitkeep" -delete
                    
                    echo "✅ Reset Complete. Run 'make up-...' to restart."
                else
                    echo "❌ Cancelled."
                fi
                break
            else
                echo "Invalid selection."
            fi
            ;;
    esac
done