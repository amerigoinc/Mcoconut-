#!/bin/bash

# Mcoconut - Simple project runner for my GitHub stuff
# Just makes it easy to grab my projects and run them from anywhere

echo "Setting up Mcoconut on your system..."

# Where we'll put everything
MC_DIR="$HOME/.mcoconut"
BIN_DIR="$HOME/.local/bin"

# Create directories if they don't exist
mkdir -p "$MC_DIR/packages"
mkdir -p "$MC_DIR/scripts" 
mkdir -p "$BIN_DIR"

# Make sure our bin directory is in the PATH
if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
    echo "Adding $BIN_DIR to your PATH..."
    echo "export PATH=\"\$PATH:$BIN_DIR\"" >> "$HOME/.bashrc"
    echo "export PATH=\"\$PATH:$BIN_DIR\"" >> "$HOME/.zshrc"
    export PATH="$PATH:$BIN_DIR"
fi

# Create the main mcoconut script
cat > "$BIN_DIR/mcoconut" << 'EOF'
#!/bin/bash

MC_DIR="$HOME/.mcoconut"

# Function to install a project
install_project() {
    local project_name=$1
    local repo_url=$2
    
    if [ -z "$project_name" ]; then
        echo "Usage: mcoconut install <project-name>"
        echo "Example: mcoconut install PatchNotesGame"
        return 1
    fi
    
    # If no URL provided, use LordWeegie's GitHub
    if [ -z "$repo_url" ]; then
        repo_url="https://github.com/LordWeegie/${project_name}.git"
    fi
    
    echo "Installing $project_name from GitHub..."
    
    local project_dir="$MC_DIR/packages/$project_name"
    
    # Check if already exists
    if [ -d "$project_dir" ]; then
        echo "Project already exists, updating..."
        cd "$project_dir"
        git pull
    else
        echo "Cloning from $repo_url"
        git clone "$repo_url" "$project_dir"
    fi
    
    # Create the runner script
    create_runner_script "$project_name" "$project_dir"
    
    echo "Done! You can now run: $project_name"
}

# Function to create the runner script based on project type
create_runner_script() {
    local name=$1
    local dir=$2
    local runner_script="$MC_DIR/scripts/$name"
    
    cd "$dir"
    
    # Figure out what kind of project this is
    if [ -f "package.json" ]; then
        # JavaScript/Node.js project
        echo "Detected JavaScript project"
        cat > "$runner_script" << NODE_RUNNER
#!/bin/bash
cd "$dir"
echo "Setting up JavaScript project..."
if [ ! -d "node_modules" ]; then
    npm install
fi
npm start
NODE_RUNNER

    elif [ -f "requirements.txt" ]; then
        # Python project
        echo "Detected Python project" 
        cat > "$runner_runner" << PYTHON_RUNNER
#!/bin/bash
cd "$dir"
echo "Installing Python dependencies..."
pip install -r requirements.txt
# Try different common entry points
if [ -f "main.py" ]; then
    python main.py
elif [ -f "app.py" ]; then
    python app.py  
elif [ -f "run.py" ]; then
    python run.py
else
    echo "No main Python file found, trying any .py file"
    python *.py
fi
PYTHON_RUNNER

    elif [ -f "*.c" ]; then
        # C project
        echo "Detected C project"
        cat > "$runner_script" << C_RUNNER
#!/bin/bash
cd "$dir"
# Look for C files to compile
for c_file in *.c; do
    if [ -f "\$c_file" ]; then
        echo "Compiling \$c_file..."
        gcc -o "$name-app" "\$c_file"
        if [ -f "$name-app" ]; then
            ./$name-app
        fi
        break
    fi
done
C_RUNNER

    elif [ -f "index.html" ]; then
        # HTML project
        echo "Detected web project"
        cat > "$runner_script" << WEB_RUNNER
#!/bin/bash
cd "$dir"
echo "Starting web server at http://localhost:8000"
echo "Press Ctrl+C to stop the server"
python3 -m http.server 8000
WEB_RUNNER

    else
        # Generic project runner
        echo "Setting up generic runner"
        cat > "$runner_script" << GENERIC_RUNNER
#!/bin/bash
cd "$dir"
echo "Running $name from $dir"
# Try various ways to start the project
if [ -f "run.sh" ]; then
    bash run.sh
elif [ -f "start.sh" ]; then
    bash start.sh
elif [ -f "main" ]; then
    ./main
elif [ -f "app" ]; then
    ./app
else
    echo "No obvious startup method found."
    echo "Here's what's in the directory:"
    ls -la
fi
GENERIC_RUNNER
    fi

    # Make the runner executable
    chmod +x "$runner_script"
    
    # Create a symlink so you can just type the project name
    ln -sf "$runner_script" "$HOME/.local/bin/$name"
}

# Function to run a project
run_project() {
    local project_name=$1
    
    if [ -z "$project_name" ]; then
        echo "Usage: mcoconut run <project-name>"
        return 1
    fi
    
    local runner="$MC_DIR/scripts/$project_name"
    
    if [ ! -f "$runner" ]; then
        echo "Project '$project_name' not found."
        echo "Install it first: mcoconut install $project_name"
        return 1
    fi
    
    echo "Starting $project_name..."
    # Use exec to replace the current process
    exec "$runner"
}

# Function to list installed projects
list_projects() {
    echo "Your installed projects:"
    if [ ! "$(ls -A $MC_DIR/scripts)" ]; then
        echo "  No projects installed yet"
        echo "  Try: mcoconut install PatchNotesGame"
    else
        for script in "$MC_DIR/scripts"/*; do
            if [ -f "$script" ]; then
                local name=$(basename "$script")
                echo "  $name"
            fi
        done
    fi
}

# Function to remove a project
remove_project() {
    local project_name=$1
    
    if [ -z "$project_name" ]; then
        echo "Usage: mcoconut remove <project-name>"
        return 1
    fi
    
    local project_dir="$MC_DIR/packages/$project_name"
    local runner_script="$MC_DIR/scripts/$project_name"
    local bin_link="$HOME/.local/bin/$project_name"
    
    # Remove the runner script
    if [ -f "$runner_script" ]; then
        rm -f "$runner_script"
        echo "Removed runner script: $project_name"
    fi
    
    # Remove the bin link
    if [ -f "$bin_link" ]; then
        rm -f "$bin_link"
        echo "Removed command link: $project_name"
    fi
    
    # Remove the project files (optional - keep commented if you want to keep the code)
    # if [ -d "$project_dir" ]; then
    #     rm -rf "$project_dir"
    #     echo "Removed project files: $project_name"
    # fi
    
    echo "Project '$project_name' has been removed"
}

# Main command handling
case "$1" in
    install|add)
        install_project "$2" "$3"
        ;;
    run|start)
        run_project "$2"
        ;;
    list|ls)
        list_projects
        ;;
    remove|rm)
        remove_project "$2"
        ;;
    help|--help)
        echo "Mcoconut - Easy project runner for LordWeegie's GitHub"
        echo ""
        echo "Commands:"
        echo "  install <name>    Install a project from GitHub"
        echo "  run <name>        Run an installed project" 
        echo "  list              Show installed projects"
        echo "  remove <name>     Remove a project"
        echo ""
        echo "Examples:"
        echo "  mcoconut install PatchNotesGame"
        echo "  mcoconut run PatchNotesGame"
        echo "  PatchNotesGame    (after install, just type the name directly!)"
        echo ""
        echo "Available projects from LordWeegie:"
        echo "  PatchNotesGame, Notepad-extension, Portfolio, Text2ASCII"
        ;;
    *)
        if [ -z "$1" ]; then
            echo "Mcoconut - Type 'mcoconut help' for usage"
        else
            echo "Unknown command: $1"
            echo "Type 'mcoconut help' for available commands"
        fi
        ;;
esac
EOF

# Make the mcoconut script executable
chmod +x "$BIN_DIR/mcoconut"

echo "Mcoconut has been installed!"
echo ""
echo "To use it, first restart your terminal or run:"
echo "  source ~/.bashrc"
echo ""
echo "Then you can install and run your projects:"
echo "  mcoconut install PatchNotesGame"
echo "  mcoconut install Text2ASCII"
echo "  mcoconut install Portfolio"
echo "  mcoconut install Notepad-extension"
echo ""
echo "After installing, just type the project name to run it:"
echo "  PatchNotesGame"
echo "  Text2ASCII"
echo ""
echo "Enjoy!"
