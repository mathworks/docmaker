/* Copyright 2024-2027 The MathWorks, Inc. */

function docmakerCopyIcon(paths) {
    return `<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16" fill="currentColor" class="copy-button-icon" aria-hidden="true">${paths}</svg>`;
}

const docmakerCopyIcons = {
    copy: docmakerCopyIcon(`
        <path d="M0 6.75C0 5.784.784 5 1.75 5h1.5a.75.75 0 0 1 0 1.5h-1.5a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-1.5a.75.75 0 0 1 1.5 0v1.5A1.75 1.75 0 0 1 9.25 16h-7.5A1.75 1.75 0 0 1 0 14.25Z"/>
        <path d="M5 1.75C5 .784 5.784 0 6.75 0h7.5C15.216 0 16 .784 16 1.75v7.5A1.75 1.75 0 0 1 14.25 11h-7.5A1.75 1.75 0 0 1 5 9.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
    `),
    check: docmakerCopyIcon('<path d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>'),
    error: docmakerCopyIcon('<path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"/>'),
};

document.querySelectorAll('pre').forEach(pre => {
    if (pre.closest('.highlight-output')) {
        return;
    }

    // Scroll the source independently so the button stays in the visible corner.
    let source = pre.firstElementChild;
    if (!source || source.tagName !== 'CODE' || pre.childNodes.length !== 1) {
        source = document.createElement('span');
        while (pre.firstChild) {
            source.appendChild(pre.firstChild);
        }
        pre.appendChild(source);
    }
    source.classList.add('copy-code-scroll');
    pre.classList.add('copy-code');

    let scrollTimer;
    source.addEventListener('scroll', () => {
        pre.classList.add('is-scrolling');
        clearTimeout(scrollTimer);
        scrollTimer = setTimeout(() => pre.classList.remove('is-scrolling'), 1000);
    });

    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'copy-button';
    button.setAttribute('aria-label', 'Copy code to clipboard');
    const tooltip = document.createElement('span');
    tooltip.className = 'copy-tooltip';
    tooltip.setAttribute('aria-hidden', 'true');
    const status = document.createElement('span');
    status.className = 'copy-status';
    status.setAttribute('role', 'status');

    const showTooltip = () => { tooltip.hidden = false; };
    button.addEventListener('mouseenter', showTooltip);
    button.addEventListener('focus', showTooltip);

    function showFeedback(label, icon, state) {
        tooltip.textContent = label;
        button.innerHTML = icon;
        button.classList.toggle('is-copied', state === 'copied');
        button.classList.toggle('copy-failed', state === 'failed');
        status.textContent = state ? label : '';
    }

    function reset(hideTooltip = false) {
        tooltip.hidden = hideTooltip;
        showFeedback('Copy code', docmakerCopyIcons.copy);
    }

    let resetTimer;
    let attempt = 0;
    button.onclick = () => {
        const currentAttempt = ++attempt;
        const report = (label, icon, state) => {
            if (attempt === currentAttempt) {
                clearTimeout(resetTimer);
                showTooltip();
                showFeedback(label, icon, state);
                resetTimer = setTimeout(() => reset(state === 'copied'), 2000);
            }
        };
        return docmakerCopyCode(source, document.body).then(
            () => report('Copied!', docmakerCopyIcons.check, 'copied'),
            error => {
                console.error('Error copying text: ', error);
                report('Copy failed', docmakerCopyIcons.error, 'failed');
            }
        );
    };

    reset();
    pre.appendChild(button);
    pre.appendChild(tooltip);
    pre.appendChild(status);
});

let docmakerBlockWithSelection = null;
document.addEventListener('selectionchange', () => {
    const selection = document.getSelection();
    const anchor = selection?.anchorNode;
    const anchorElement = anchor instanceof Element ? anchor : anchor?.parentElement;
    const source = anchorElement?.closest('.copy-code-scroll');
    const selectedBlock = source && selection.toString().trim() ? source.parentElement : null;
    if (selectedBlock !== docmakerBlockWithSelection) {
        docmakerBlockWithSelection?.classList.remove('has-source-selection');
        selectedBlock?.classList.add('has-source-selection');
        docmakerBlockWithSelection = selectedBlock;
    }
});

function docmakerCopyCode(source, body) {
    // Trim trailing spaces from each line and remove extra whitespace at the end
    const code = source.textContent.split('\n')
        .map(line => line.replace(/\s+$/, ''))
        .join('\n')
        .trim();
    return docmakerCopyToClipboard(code, body);
}

function docmakerCopyToClipboard(text, body) {
    return new Promise((resolve, reject) => {
        // Try using the modern Clipboard API
        if (navigator.clipboard && navigator.clipboard.writeText) {
            navigator.clipboard.writeText(text)
                .then(() => {
                    console.log('Text copied to clipboard using Clipboard API');
                    resolve(); // Resolve the promise on success
                })
                .catch(err => {
                    oldCopyToClipboard(text, body, resolve, reject);
                });
        } else {
            // Fallback to execCommand if Clipboard API is not supported
            oldCopyToClipboard(text, body, resolve, reject);
        }
    });

    // Fallback method using execCommand
    function oldCopyToClipboard(text, body, resolve, reject) {
        const textArea = document.createElement('textarea');
        textArea.value = text;
        textArea.style.position = 'fixed';
        textArea.style.opacity = '0';
        const previousFocus = document.activeElement;
        body.appendChild(textArea);
        textArea.select();
        try {
            const successful = document.execCommand('copy');
            if (successful) {
                console.log('Text copied to clipboard using execCommand');
                resolve(); // Resolve the promise on success
            } else {
                reject(new Error('Failed to copy text using execCommand'));
            }
        } catch (err) {
            console.error('Oops, unable to copy using execCommand', err);
            reject(err); // Reject the promise on error
        } finally {
            body.removeChild(textArea);
            if (previousFocus && previousFocus !== body) {
                previousFocus.focus();
            }
        }
    }
}
