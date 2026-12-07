if exists('g:loaded_nerdtree_move_selected')
    finish
endif
let g:loaded_nerdtree_move_selected = 1

augroup NERDTreeMoveSelected
    autocmd!
    autocmd FileType nerdtree call s:SetupMoveCommand()
augroup END

function! s:SetupMoveCommand() abort
    command! -buffer -range -nargs=? Mv call NERDTreeMoveSelected(<line1>, <line2>, <q-args>)
    cnoreabbrev <buffer> <expr> mv (getcmdtype() ==# ':' && getcmdline() =~# "^\\('<,'>\\)\\=mv$") ? 'Mv' : 'mv'
endfunction

function! NERDTreeMoveCompleteDirs(ArgLead, CmdLine, CursorPos) abort
    let l:rootDir = b:NERDTree.root.path.str()
    let l:entries = globpath(l:rootDir, a:ArgLead . '*', 0, 1)
    let l:dirs = []
    for l:entry in l:entries
        if isdirectory(l:entry)
            let l:name = fnamemodify(l:entry, ':t')
            if l:name !=# '.' && l:name !=# '..'
                call add(l:dirs, l:name)
            endif
        endif
    endfor
    return l:dirs
endfunction

function! NERDTreeMoveSelected(startline, endline, ...) abort
    let l:nodes = []
    let l:seen = {}
    for l:lnum in range(a:startline, a:endline)
        try
            let l:path = b:NERDTree.ui.getPath(l:lnum)
            if empty(l:path)
                continue
            endif
            let l:node = b:NERDTree.root.findNode(l:path)
            if empty(l:node) || l:node.isRoot()
                continue
            endif
            let l:key = l:node.path.str()
            if !has_key(l:seen, l:key)
                let l:seen[l:key] = 1
                call add(l:nodes, l:node)
            endif
        catch
        endtry
    endfor

    if empty(l:nodes)
        call nerdtree#echoWarning('No valid items selected')
        return
    endif

    let l:rootDir = b:NERDTree.root.path.str()
    let l:targetInput = a:0 > 0 ? trim(a:1) : ''
    if empty(l:targetInput)
        let l:targetInput = trim(input(
            \ 'Move ' . len(l:nodes) . ' item(s) to dir (new or existing): ',
            \ '',
            \ 'customlist,NERDTreeMoveCompleteDirs'
        \ ))
    endif

    if empty(l:targetInput)
        call nerdtree#echo('Move aborted')
        return
    endif

    if l:targetInput =~# '^[/~]'
        let l:targetDir = fnamemodify(expand(l:targetInput), ':p')
    else
        let l:targetDir = fnamemodify(l:rootDir . '/' . l:targetInput, ':p')
    endif
    let l:targetDir = substitute(l:targetDir, '/\+$', '', '')

    if !isdirectory(l:targetDir)
        if filereadable(l:targetDir)
            call nerdtree#echoWarning('Target exists and is a file: ' . l:targetDir)
            return
        endif
        let l:confirm = input('Create new directory "' . l:targetInput . '"? (yes/no): ')
        if tolower(trim(l:confirm)) !~# '^y\%(es\)\=$'
            call nerdtree#echo('Move aborted')
            return
        endif
        try
            call mkdir(l:targetDir, 'p')
        catch
            call nerdtree#echoWarning('Could not create directory: ' . l:targetDir)
            return
        endtry
    endif

    let l:moved = 0
    for l:node in l:nodes
        let l:src = substitute(l:node.path.str(), '/\+$', '', '')
        if l:targetDir ==# l:src || stridx(l:targetDir . '/', l:src . '/') == 0
            call nerdtree#echoWarning('Cannot move "' . fnamemodify(l:src, ':t') . '" into itself')
            continue
        endif
        let l:dest = l:targetDir . '/' . fnamemodify(l:src, ':t')
        if l:dest ==# l:src
            continue
        endif
        try
            call l:node.rename(l:dest)
            let l:moved += 1
        catch /^NERDTree/
            call nerdtree#echoWarning('Could not move: ' . l:src)
        endtry
    endfor

    call b:NERDTree.root.refresh()
    call NERDTreeRender()
    redraw!
    call nerdtree#echo('Moved ' . l:moved . ' item(s) to ' . l:targetDir)
endfunction
