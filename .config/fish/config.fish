# Keep the vim habits.
fish_vi_key_bindings

## env vars

if command --query helium-browser
    set --export BROWSER helium-browser
end

# Editor settings.
if command --query nvim
    set --export EDITOR nvim

    # Prefer using --clean, to ensure we don't run random plugins as root.
    set --export SUDO_EDITOR "nvim --clean"
else if command --query vim
    set --export EDITOR vim
    set --export SUDO_EDITOR "vim --clean"
else
    set --export EDITOR vi
end

# SSH auth thing. Don't quite get it, but is needed for Radicle.
if not set --query SSH_AUTH_SOCK
    set --export SSH_AUTH_SOCK $XDG_RUNTIME_DIR/ssh-agent.socket
end

## initializing some things

if command --query opam
    eval (opam env)
end

if command --query niri
    niri completions fish | source
end

if command --query zoxide
    zoxide init fish | source
end

## Aliases and wrappers for some commands.

alias la "ls -a"
alias ll "ls -l"

# Force confirmation, to avoid accidentally annihilating files.
alias rm "rm -i" 

# Gotta have a neofetch!
if command --query fastfetch
    function neofetch --wraps="fastfetch"
        fastfetch --config neofetch $argv
    end
end

# Replace ls with eza if available. Very good for QoL.
if command --query eza
    function ls --wraps="eza"
        eza $argv
    end

    function tree --wraps="eza"
        eza -T $argv
    end
end

## Functions

# Greeting!
function fish_greeting
    set --local GREETING (string join '' \
        (set_color --bold efcf40)">"\
        (set_color ef9540)"<"\
        (set_color ea3838)">"\
        (set_color normal)" " "welcome to fish, the friendly interactive shell")
    printf "%s\n\n" "$GREETING"
end

# Check if a command exists. If it does, return 0, otherwise print an error
# saying it should be installed and return 1.
# param 1: command name
function require
    if not command --query $argv[1]
        echo "you need $argv[1] to run this command, it isn't installed!"
        return 1
    end

    return 0
end

# Simply a wrapper to run lazygit on my yadm repository.
function lyd
    require yadm; or return 1
    require lazygit; or return 1

    yadm enter lazygit
end

# Function to compile and run various types of source files.
# Only works for relative links.
# Param 1: The path to the file
# If extra arguments are passed, those will go to the compiler or interpreter
function run
    if not test -n "$argv[1]"
        echo "run what?"
        return 1
    end

    if not test -e $argv[1]
        echo "$argv[1] is not a file that exists."
        return 1
    end

    set --local EXT (path extension $argv[1])
    set --local OUT (path basename -E $argv[1])

    switch $EXT
        case .c
            require cc; or return 1
            cc $argv[1] -o $OUT $argv[2..] && ./$OUT && rm -f $OUT
        case .cpp
            require c++; or return 1
            c++ $argv[1] -o $OUT $argv[2..] && ./$OUT && rm -f $OUT
        case .odin
            require odin; or return 1
            odin run $argv[1] -file $argv[2..] && rm -f $OUT
        case .lua
            require lua; or return 1
            lua $argv[1] $argv[2..]
        case .py
            require python3; or return 1
            python3 $argv[1] $argv[2..]
        case .cr
            require crystal; or return 1
            crystal run $argv[1] $argv[2..]
        case .rs
            require rustc; or return 1
            rustc $argv[1] $argv[2..] && ./$OUT && rm -f $OUT
        case .dart
            require dart; or return 1
            dart --enable-asserts $argv[1] $argv[2..] # Allow assertions to work
        case .go
            require go; or return 1
            go run $argv[1] $argv[2..]
        case .zn
            require zen; or return 1
            zen $argv[1] $argv[2..]
        case .zig
            require zig; or return 1
            zig run $argv[1] $argv[2..]
        case "*"
            echo "$EXT is not a filetype supported by run." 1>&2
            echo "Available options: c, cpp, odin, lua, py, cr, rs, dart, zn, zig" 1>&2
            return 1
    end
end

# Same as [run] but reruns when the file changes.
# Requires the inotifywait command to be available.
# Param 1: filename
function wrun
    require inotifywait; or return 1
    run $argv[1]; or return 1

    while true
        inotifywait -e modify $argv[1] &>/dev/null
        clear
        run $argv[1]
    end
end

# Function to make a directory and switch to it.
# Param 1: name of directory
function mkcd --wraps="mkdir"
    mkdir -p $argv[1] $argv[2..]
    and cd $argv[1]
end

# Create a temporary scratch workspace (directory) and open a shell in it. Once
# you close the shell the entire directory will be deleted.
# Provide the -r or --record flag to record the session in a text file. This
# functionality needs asciinema to be installed.
function scr
    argparse h/help r/record -- $argv; or return
    if set -ql _flag_h
        echo "usage: scr [-h | --help] [-r | --record]"
        return 0
    end

    if set -ql _flag_record
        require asciinema; or return 1
    end

    set --local SCRATCH_DIR "/tmp/scratch-$(random)"
    set --local SCRATCH_ENTER '
        env SCRATCH_WORKSPACE=$SCRATCH_DIR fish -C \'
            functions -c fish_prompt __fish_prompt_orig
            function fish_prompt
                echo [(set_color red)scratch(set_color --reset)]
                __fish_prompt_orig
            end\''

    mkdir -p $SCRATCH_DIR
    pushd $SCRATCH_DIR
    echo "entering scratch workspace"

    if set -ql _flag_record
        asciinema record \
            $HOME/"$(path basename $SCRATCH_DIR)"_recording.txt \
            -c "$SCRATCH_ENTER"
    else
        eval "$SCRATCH_ENTER"
    end

    echo "exiting scratch workspace"
    popd
    rm -rf $SCRATCH_DIR
end

# Copy the current scratch workspace created by [scr] to $HOME.
# Only works when within a scratch workspace, of course.
function scrsave
    if not test -n "$SCRATCH_WORKSPACE"
        echo "not in a scratch workspace!"
        return 1
    end

    set -l destname $argv[1]
    if test -z "$destname"
        set destname (path basename "$SCRATCH_WORKSPACE")
    end

    cp -r "$SCRATCH_WORKSPACE" "$HOME/$destname"
    echo "scratch workspace saved as ~/$destname!"
end
