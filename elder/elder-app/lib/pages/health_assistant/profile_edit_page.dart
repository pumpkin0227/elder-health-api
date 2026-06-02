import 'package:flutter/material.dart';
import 'package:elder_app/models/user_profile.dart';
import 'package:elder_app/services/database_service.dart';

/// 用户健康档案编辑页面
class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key});

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _formKey = GlobalKey<FormState>();

  final List<String> _commonConditions = [
    '高血压',
    '糖尿病',
    '骨质疏松',
    '心脏病',
    '哮喘',
    '关节炎',
  ];

  final List<String> _genders = ['男', '女', '其他'];

  UserProfile? _profile;
  final _ageController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final _allergiesController = TextEditingController();
  String? _selectedGender;
  final List<String> _selectedConditions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      _profile = await DatabaseService.instance.getUserProfile();
      if (_profile != null) {
        _ageController.text = _profile?.age?.toString() ?? '';
        _selectedGender = _profile?.gender;
        _emergencyContactController.text = _profile?.emergencyContact ?? '';
        _selectedConditions.addAll(_profile?.knownConditions ?? []);
        _allergiesController.text = _profile?.allergies?.join('、') ?? '';
      }
    } catch (e) {
      debugPrint('加载档案失败: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final profile = UserProfile(
        id: _profile?.id,
        age: int.tryParse(_ageController.text),
        gender: _selectedGender,
        knownConditions: List.from(_selectedConditions),
        allergies: _allergiesController.text.isNotEmpty
            ? _allergiesController.text
                .split('、')
                .where((s) => s.isNotEmpty)
                .toList()
            : null,
        emergencyContact: _emergencyContactController.text,
      );

      await DatabaseService.instance.saveUserProfile(profile);
      _profile = profile;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('档案保存成功！')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _ageController.dispose();
    _emergencyContactController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('健康档案'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF5A623),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle('基本信息'),
                    _buildAgeField(),
                    const SizedBox(height: 16),
                    _buildGenderSelector(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('健康信息'),
                    _buildKnownConditions(),
                    const SizedBox(height: 16),
                    _buildAllergiesField(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('紧急联系'),
                    _buildEmergencyContactField(),
                    const SizedBox(height: 32),
                    _buildSaveButton(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF333333),
        ),
      ),
    );
  }

  Widget _buildAgeField() {
    return TextFormField(
      controller: _ageController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: '年龄',
        hintText: '请输入您的年龄',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
      validator: (value) {
        if (value?.isNotEmpty == true) {
          final age = int.tryParse(value!);
          if (age == null || age < 0 || age > 150) {
            return '请输入有效的年龄';
          }
        }
        return null;
      },
    );
  }

  Widget _buildGenderSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '性别',
            style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
          ),
          const SizedBox(height: 8),
          Row(
            children: _genders.map((gender) {
              final isSelected = _selectedGender == gender;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(gender),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedGender = selected ? gender : null;
                      });
                    },
                    selectedColor: const Color(0xFFF5A623),
                    labelStyle: TextStyle(
                      color:
                          isSelected ? Colors.white : const Color(0xFF333333),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildKnownConditions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '已知疾病（可多选）',
            style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _commonConditions.map((condition) {
              final isSelected = _selectedConditions.contains(condition);
              return FilterChip(
                label: Text(condition),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedConditions.add(condition);
                    } else {
                      _selectedConditions.remove(condition);
                    }
                  });
                },
                selectedColor: const Color(0xFFF5A623),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF333333),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAllergiesField() {
    return TextFormField(
      controller: _allergiesController,
      maxLines: 2,
      decoration: InputDecoration(
        labelText: '过敏药物',
        hintText: '如有多种药物过敏，请用顿号（、）分隔',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildEmergencyContactField() {
    return TextFormField(
      controller: _emergencyContactController,
      keyboardType: TextInputType.phone,
      decoration: InputDecoration(
        labelText: '紧急联系电话',
        hintText: '请输入紧急联系人电话',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _saveProfile,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFF5A623),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: const Text(
        '保存档案',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}
