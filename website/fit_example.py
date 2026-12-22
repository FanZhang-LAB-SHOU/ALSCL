"""Add optional single-model examples to the home page before indexing it."""
from bs4 import BeautifulSoup
from example_output import Results

SETUP = 'library(ALSCL)\ndata("YTF_example")\nx <- YTF_example\n'
# The code shown for one model: the fit, then its checks in the same session.
SINGLE_MODEL = {
    key: (SETUP + f'''{fit} <- run_{key}(x, silent = TRUE)
diagnose_model(x$data.CatL, {fit})
plot_SSB({fit}, se = TRUE)''',
          f'''diagnose_model(x$data.CatL, {fit})
plot_residuals({fit}, facet_by = "year")''')
    for key, fit in [('acl', 'a'), ('alscl', 'b')]}


def add_fit_example(soup, lang, md):
    """Keep the existing comparison as the default with or without JavaScript."""
    zh = lang == 'zh'
    first = soup.select_one('#basic-use ~ .highlight')
    checks = soup.select_one('#check-fit ~ .highlight')

    def code_block(code):
        return BeautifulSoup(md(f'```r\n{code}\n```'), 'html.parser').select_one('.highlight')

    # Each primary example can be copied into a fresh R session after installation.
    # Diagnostics continue in that session, using only the selected fit(s).
    combined = first.pre.get_text().strip()
    setup = 'library(ALSCL)\n'
    if not combined.startswith(setup):
        combined = setup + combined
    setup = combined.split('a <- run_acl(', 1)[0]
    if setup != SETUP:
        raise ValueError('Review the home page model selector after changing the YTF setup.')
    both = code_block(combined)
    first.replace_with(both)
    both['data-fit-view'] = checks['data-fit-view'] = 'both'
    for node in checks.find_next_siblings():
        if node.name != 'figure':
            break
        node['data-fit-view'] = 'both'

    # These parts of the worked example require a comparison between models.
    image = soup.select_one('#basic-use ~ p img[src$="/ytf/compare_ts.png"]')
    comparison = next(node for node in soup.select('#check-fit ~ p code')
                      if node.get_text() == 'comparison$comparison$eligible')
    image.find_parent('p')['data-fit-view'] = 'both'
    comparison.find_parent('p')['data-fit-view'] = 'both'

    choice = soup.new_tag('fieldset', attrs={'class': 'fit-choice', 'hidden': ''})
    legend = soup.new_tag('legend')
    legend.string = '选择模型' if zh else 'Fit in R'
    choice.append(legend)
    options = soup.new_tag('div')
    choice.append(options)
    both.insert_before(choice)

    for key, label in [('acl', 'ACL'), ('alscl', 'ALSCL'), ('both', '比较两个模型' if zh else 'Compare both')]:
        option = soup.new_tag('label')
        radio = soup.new_tag('input', attrs={'type': 'radio', 'name': 'fit-model', 'value': key})
        if key == 'both':
            radio['checked'] = ''
        span = soup.new_tag('span')
        span.string = label
        option.extend([radio, span])
        options.append(option)

    for key, fit, description in [
        ('acl', 'a', 'ACL 按年龄跟踪尾数。' if zh else 'ACL tracks numbers at age.'),
        ('alscl', 'b', 'ALSCL 同时按年龄和体长跟踪尾数。' if zh else 'ALSCL tracks numbers by age and length.'),
    ]:
        guide = '查看拟合参数' if zh else 'See fitting options'
        hint = soup.new_tag('p', attrs={'class': 'fit-hint'})
        hint.append(description + ' ')
        link = soup.new_tag('a', href=f'reference/run_{key}.html#arguments')
        link.string = guide
        hint.append(link)
        # The code and the recorded results of this model.
        results = Results(f'index-{key}', lang)
        script, residuals = (
            BeautifulSoup(results.fill(md('```r\n' + results.code(code, block) + '\n```'))
                          + results.plots(block), 'html.parser').find_all(recursive=False)
            for block, code in zip('12', SINGLE_MODEL[key]))
        for node in [hint, *script, *residuals]:
            node['data-fit-view'] = key
            node['hidden'] = ''
        both.insert_before(hint, *script)
        checks.insert_before(*residuals)
