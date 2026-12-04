const markdown = window.markdownit({ html: false, breaks: true })
    .use(texmath, { engine: katex, delimiters: ["brackets", "dollars"], katexOptions: { trust: false } });
markdown.disable("image");
// Compatibility with replies that put bare bracket delimiters on their own lines.
markdown.block.ruler.before("paragraph", "bracketed_formula", (state, start, end, silent) => {
    const line = i => state.src.slice(state.bMarks[i] + state.tShift[i], state.eMarks[i]);
    if (line(start) !== "[" || start + 2 >= end || !/^\\[a-zA-Z]/.test(line(start + 1))) return false;
    let close = start + 2;
    while (close < end && line(close) !== "]") {
        if (!line(close).trim() || line(close) === "[") return false;
        close++;
    }
    if (close === end) return false;
    if (!silent) {
        const token = state.push("math_block", "math", 0);
        token.block = true;
        token.map = [start, close + 1];
        token.content = state.getLines(start + 1, close, state.blkIndent, false);
        state.line = close + 1;
    }
    return true;
});
window.setPalette = colors => {
    for (const [name, value] of Object.entries(colors)) {
        document.documentElement.style.setProperty("--" + name, value);
    }
};
let activeChat;
window.showMessages = (rows, chat) => {
    const list = document.getElementById("messages");
    const switched = chat !== activeChat;
    const outgoing = rows.length > list.children.length && rows.length > 0 && !rows[rows.length - 1].assistant;
    const follow = switched || outgoing || window.innerHeight + window.scrollY >= document.body.scrollHeight - 80;
    if (switched) list.replaceChildren();
    activeChat = chat;
    rows.forEach((row, i) => {
        let node = list.children[i];
        if (node && node.dataset.id === row.id) return;
        const article = document.createElement("article");
        article.className = row.assistant ? "assistant" : "user";
        article.setAttribute("aria-label", row.assistant ? "Ответ нейросети" : "Ваше сообщение");
        article.dataset.id = row.id;
        article.innerHTML = markdown.render(row.text);
        if (node) node.replaceWith(article); else list.append(article);
    });
    while (list.children.length > rows.length) list.lastChild.remove();
    if (follow) requestAnimationFrame(() => window.scrollTo(0, document.body.scrollHeight));
};
