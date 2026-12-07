if exists('g:loaded_nerdtree_delete_dir')
    finish
endif
let g:loaded_nerdtree_delete_dir = 1

call NERDTreeAddKeyMap({
    \ 'key': 'dd',
    \ 'callback': 'NERDTreeDeleteDirPrompt',
    \ 'quickhelpText': 'delete directory (yes/no)',
    \ 'scope': 'DirNode',
    \ 'override': 1,
\ })

function! NERDTreeDeleteDirPrompt(dirnode)
    let l:path = a:dirnode.path.str()
    let l:choice = input('Delete directory "' . l:path . '"? (yes/no): ')
    if tolower(trim(l:choice)) =~# '^y\%(es\)\=$'
        try
            call a:dirnode.delete()
            call NERDTreeRender()
            redraw!
            call nerdtree#echo('Deleted ' . l:path)
        catch /^NERDTree/
            call nerdtree#echoWarning('Could not remove directory: ' . l:path)
        endtry
    else
        call nerdtree#echo('Delete aborted')
    endif
endfunction
