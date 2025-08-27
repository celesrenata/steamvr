#!/bin/bash

echo "=== Creating users from auth mechanism ==="

# Process /root/createusers.txt for auth system
if [ -f /root/createusers.txt ]; then
    echo "Processing /root/createusers.txt..."
    while IFS=: read -r username password is_sudo; do
        # Skip empty lines and comments
        [[ -z "$username" || "$username" =~ ^#.*$ ]] && continue
        
        echo "Creating auth user: $username (sudo: $is_sudo)"
        
        # Check if user already exists
        if id "$username" &>/dev/null; then
            echo "User $username already exists, updating password and settings..."
        else
            # Create user with home directory and UID 1001
            useradd -m -u 1001 -s /bin/bash "$username"
            echo "User $username created with UID 1001"
        fi
        
        # Set password (plain text)
        echo "$username:$password" | chpasswd
        echo "Password set for $username"
        
        # Add to sudo group if requested
        if [ "$is_sudo" = "Y" ] || [ "$is_sudo" = "y" ]; then
            usermod -aG sudo "$username"
            echo "$username added to sudo group"
            
            # Allow passwordless sudo for convenience
            echo "$username ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$username"
            chmod 440 "/etc/sudoers.d/$username"
        fi
        
        # Add to essential groups
        usermod -aG audio,video,input,dialout,plugdev "$username"
        
        # Create runtime directory
        USER_ID=$(id -u "$username")
        mkdir -p "/run/user/$USER_ID"
        chown "$username:$username" "/run/user/$USER_ID"
        chmod 700 "/run/user/$USER_ID"
        
        # Set up workspace permissions
        if [ -d /workspace ]; then
            chown -R "$username:$username" /workspace
            chmod -R 755 /workspace
            
            # Ensure games directory has full permissions
            if [ -d /workspace/games ]; then
                chown -R "$username:$username" /workspace/games
                chmod -R 755 /workspace/games
                # Make executables runnable
                find /workspace/games -type f -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
                find /workspace/games -type f -name "*.exe" -exec chmod +x {} \; 2>/dev/null || true
            fi
        fi
        
        # Create .Xclients for desktop session
        echo "mate-session" > "/home/$username/.Xclients"
        chown "$username:$username" "/home/$username/.Xclients"
        chmod +x "/home/$username/.Xclients"
        
        echo "User $username setup complete"
        
    done < /root/createusers.txt
else
    echo "No /root/createusers.txt found - no users will be created"
fi

echo "=== User creation complete ==="
