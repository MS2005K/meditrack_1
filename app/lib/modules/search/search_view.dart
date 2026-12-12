import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/profile_widgets.dart';
import '../../widgets/state_views.dart';
import 'search_controller.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _controller = Get.find<GlobalSearchController>();
  final _input = TextEditingController();

  static const _labels = {
    SearchCategory.all: 'All',
    SearchCategory.medicines: 'Medicines',
    SearchCategory.appointments: 'Appointments',
    SearchCategory.records: 'Records',
  };

  @override
  void initState() {
    super.initState();
    // Start every visit with a clean search.
    _controller.query.value = '';
    _controller.category.value = SearchCategory.all;
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _useTerm(String term) {
    _input.text = term;
    _controller.query.value = term;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Search'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: AppTextField(
              controller: _input,
              hint: 'Search your medicines, visits, records',
              icon: AppIcons.search,
              textInputAction: TextInputAction.search,
              onChanged: (v) => _controller.query.value = v,
              onSubmitted: _controller.remember,
            ),
          ),
          SizedBox(
            height: 44,
            child: Obx(() => ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final c in SearchCategory.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_labels[c]!),
                          selected: _controller.category.value == c,
                          onSelected: (_) => _controller.category.value = c,
                        ),
                      ),
                  ],
                )),
          ),
          Expanded(child: Obx(_buildBody)),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.query.value.trim().isEmpty) return _recent();
    if (_controller.isLoading) return const LoadingView();
    final results = _controller.results;
    if (results.isEmpty) {
      return const EmptyView(
        icon: AppIcons.search,
        title: 'No results',
        message: 'Try a different word or category.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final r = results[i];
        return AppCard(
          onTap: () {
            _controller.remember(_controller.query.value);
            Get.toNamed(r.route, arguments: r.arguments);
          },
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconBadge(icon: r.icon, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall),
                    Text(r.subtitle,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _recent() {
    final recent = _controller.recent;
    if (recent.isEmpty) {
      return const EmptyView(
        icon: AppIcons.search,
        title: 'Search your health data',
        message: 'Find medicines, appointments and health records quickly.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        SectionHeader(
          title: 'Recent searches',
          actionLabel: 'Clear',
          onAction: _controller.clearRecent,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final term in recent)
              ActionChip(label: Text(term), onPressed: () => _useTerm(term)),
          ],
        ),
      ],
    );
  }
}
