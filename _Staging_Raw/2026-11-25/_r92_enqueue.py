# -*- coding: utf-8 -*-
"""R92 入队：4 绿新增 + 2 条工具垃圾行标 dropped 留证（不删行）。"""
import io, json, collections

ROOT = r'C:\Library\_Staging_Raw\candidate_queue.jsonl'
rows = [json.loads(l) for l in io.open(ROOT, encoding='utf-8') if l.strip()]
print('before:', len(rows))
assert not any(r.get('round') == 'R92' for r in rows), 'R92 已写过，勿重复'

d1 = {
    'name': 'VAR_INPUT', 'suggest_category': 'DL_Base', 'kind': 'FB', 'tier': 'yellow',
    'license': 'WTFPL', 'license_class': 'yellow',
    'source_url': 'https://github.com/OttoMeister/Siemens-Tia-Portal-PID-Controller',
    'commit': None,
    'extraction_point': 'VAR_INPUT (Source/Legacy/fb_PI-Regler_S7_300_V15.0.2.SCL)',
    'signature': 'ir_Istwert:Real, ir_Sollwert:Real', 'loc': 56,
    'dialect': ['S7-300 TIA SCL'],
    'defense_gaps': ['SIG 正则把 VAR_INPUT 误当 FUNCTION_BLOCK 名（R92 第 6 次复现），非真实组件'],
    'dedup': {'name': 'fail', 'fingerprint': 'new', 'semantic': 'reject'},
    'priority': 0, 'fp': '59f98ec604c49252', 'status': 'dropped',
    'drop_reason': 'tool-sig-regex-false-positive', 'round': 'R92', 'code_excerpt': None,
    'harvested_at': '2026-11-25T13:00:00+08:00',
    'provenance': {'mode': 'rejected', 'repo': 'OttoMeister/Siemens-Tia-Portal-PID-Controller', 'round': 'R92'},
}
d2 = {
    'name': 'E_SMStatus', 'suggest_category': 'DL_Base', 'kind': 'TYPE', 'tier': 'green',
    'license': 'MIT', 'license_class': 'green',
    'source_url': 'https://github.com/RWTH-EBC/AixOCAT', 'commit': 'HEAD',
    'extraction_point': 'E_SMStatus (Examples/HeatPumpTestBenchControl/.../DUTs/E_SMStatus.TcDUT)',
    'signature': '无 VAR_INPUT（TYPE 定义）', 'loc': 15, 'dialect': [],
    'defense_gaps': ['纯枚举定义，无行为逻辑；与根队列存量 E_SMStatus 重名（工效净增 0）'],
    'dedup': {'name': 'fail', 'fingerprint': 'dup', 'semantic': 'dup'},
    'priority': 0, 'fp': '5f1ec6083e1a7301', 'status': 'dropped',
    'drop_reason': 'queue-name-duplicate(E_SMStatus 已存 2 行)', 'round': 'R92', 'code_excerpt': None,
    'harvested_at': '2026-11-25T13:01:00+08:00',
    'provenance': {'mode': 'rejected', 'repo': 'RWTH-EBC/AixOCAT', 'round': 'R92'},
}
rows += [d1, d2]

CM = 'https://github.com/PLCnext/CoffeeMachineDemo/blob/8776629fd4bbaf6bd2c90748fc71e6178111f4a0/'
DDS = 'https://github.com/PLCnext/PLCnext_DDS_App/blob/af1d7c9b36213889b7f18c990bee0092a19bab16/'
CM_P = 'PLCnext/CoffeeMachineDemo'
DDS_P = 'PLCnext/PLCnext_DDS_App'
CH = 'codeload tar.gz -> .pcweax/.pcwex 内 PROJECT/Logical Elements/*.pou/*.st'
LICV = 'LICENSE 正文核验（MIT License / Copyright (c) 2021 PLCnext Technology）'

new = [
    {
        'name': 'FB_DL_CoffeeBeanDosing', 'suggest_category': 'DL_Process', 'kind': 'FB',
        'tier': 'green', 'license': 'MIT', 'license_class': 'green',
        'source_url': CM + 'CoffeeMachine_nSK_V5_0__2025_0.pcweax -> PROJECT/Logical%20Elements/PG_LevelControl.pou/CoffeeBeans.st',
        'commit': '8776629fd4bbaf6bd2c90748fc71e6178111f4a0',
        'extraction_point': 'PG_LevelControl/CoffeeBeans.st 原料消耗计量（杯型切换 rFactor + 强度乘算 + 低料位报错）区段',
        'signature': 'uiIntensity:UINT, xStartButton:BOOL, xPot:BOOL -> rCurrentCoffeeAmount:REAL, xNoCoffeeBeans:BOOL',
        'loc': 19,
        'dialect': ['INPORT_/OUTPORT_ 端口命名', 'EN_StatusInfo 枚举依赖', 'R_TRIG 实例名硬绑定'],
        'defense_gaps': [
            '余量扣减无下界钳位：ELSIF 支路直接写 0 并置错，负增量累积后无连续性保护',
            '魔数 0.001/0.0005 与低料位阈值 9.5 硬编码，无量程参数化',
            'R_TRIG_StartPressed 为 POU 级单例，多实例重入不安全',
            '写 enMachineStatus 属跨 POU 副作用，与本 POU 状态机耦合',
        ],
        'dedup': {'name': 'pass', 'fingerprint': 'new', 'semantic': 'new'},
        'priority': 1, 'fp': '825c614a15019e58',
        'harvested_at': '2026-11-25T13:05:00+08:00', 'code_excerpt': None,
        'note': '④啤酒酿造族语义参照件（投料计量/料仓余量→低料位报错）；可改写，须保留 MIT 版权声明进 NOTICE',
        'provenance': {'mode': 'rewrite', 'license_verified_by': LICV, 'repo': CM_P, 'round': 'R92', 'channel': CH},
    },
    {
        'name': 'FB_DL_MachineStatusFSM', 'suggest_category': 'DL_Base', 'kind': 'FB',
        'tier': 'green', 'license': 'MIT', 'license_class': 'green',
        'source_url': CM + 'CoffeeMachine_nSK_V5_0__2025_0.pcweax -> PROJECT/Logical%20Elements/PG_LevelControl.pou/StatusInfo.st',
        'commit': '8776629fd4bbaf6bd2c90748fc71e6178111f4a0',
        'extraction_point': 'PG_LevelControl/StatusInfo.st 设备状态机（Error 优先短路 + Ready/Grinding/Filling/Stopped 分支）',
        'signature': 'xStartButton:BOOL, xGrinderFinish:BOOL, xGrinderBlocked:BOOL, xReset:BOOL, xStopFilling:BOOL',
        'loc': 41,
        'dialect': ['INPORT_/OUTPORT_ 端口命名', 'EN_StatusInfo 枚举依赖'],
        'defense_gaps': [
            'IF/ELSIF 链无最终 ELSE：非法或未知信号组合下状态保持旧值，无兜底',
            'Error 支路未显式清零 xGrinding，机械复位后残留运行标志',
            '无状态迁移白名单与迁移事件戳，不可审计',
            'blocked 与 finish 语义互斥未定义优先级表',
        ],
        'dedup': {'name': 'pass', 'fingerprint': 'new', 'semantic': 'new'},
        'priority': 1, 'fp': '00c96b0df20286a7',
        'harvested_at': '2026-11-25T13:05:30+08:00', 'code_excerpt': None,
        'note': '通用设备状态机语义（错误优先短路）；可改写，须保留 MIT 版权声明进 NOTICE',
        'provenance': {'mode': 'rewrite', 'license_verified_by': LICV, 'repo': CM_P, 'round': 'R92', 'channel': CH},
    },
    {
        'name': 'FB_DL_CycleTimeJitterStats', 'suggest_category': 'DL_Base', 'kind': 'FB',
        'tier': 'green', 'license': 'MIT', 'license_class': 'green',
        'source_url': DDS + 'EngProj/AXCF2152/DDS_RoundTrip_AXCF2152.pcwex -> PROJECT/Logical%20Elements/Main.pou/Code.st',
        'commit': 'af1d7c9b36213889b7f18c990bee0092a19bab16',
        'extraction_point': 'Main.pou/Code.st 周期抖动统计（microtick 差值 + UDINT 回绕补正 + min/max 跟踪 + reset）',
        'signature': 'udiTicksIn:UDINT, udiTicksOut:UDINT, xReset:BOOL -> udiMaxTicksDiff:UDINT, udiMinTicksDiff:UDINT',
        'loc': 33,
        'dialect': ['PBCL_SysGetMicrotick_2 平台函数'],
        'defense_gaps': [
            'udiMinTicksDiff 初值 100000 为魔数，重置语义与真实最小区间不一致',
            '回绕判据硬编码 UDINT#4294967295，应为类型上界常量',
            'xReset 只清 min/max 不重设 udiTicksIn 基线，复位后首周期计入巨大差值',
            'AXCF3152 变体缺回绕补正分支，同源两文件实现不一致，移植须择一并二次核验',
        ],
        'dedup': {'name': 'pass', 'fingerprint': 'new',
                  'semantic': 'new-near（FC_DL_DoubleCycleTimeEstimate 为估算件，本件为实测抖动统计，非同义）'},
        'priority': 1, 'fp': '21a4f4bef5ffecf7',
        'harvested_at': '2026-11-25T13:06:00+08:00', 'code_excerpt': None,
        'note': 'PLCnext 通道新发现（真 org 名 PLCnext，非 PLCnext-Community）；可改写，须保留 MIT 版权声明进 NOTICE',
        'provenance': {'mode': 'rewrite', 'license_verified_by': LICV, 'repo': DDS_P, 'round': 'R92', 'channel': CH},
    },
    {
        'name': 'FB_DL_ByteRingBatchFill', 'suggest_category': 'DL_MathData', 'kind': 'FB',
        'tier': 'green', 'license': 'MIT', 'license_class': 'green',
        'source_url': DDS + 'EngProj/AXCF2152/DDS_RoundTrip_AXCF2152.pcwex -> PROJECT/Logical%20Elements/Main.pou/Code.st',
        'commit': 'af1d7c9b36213889b7f18c990bee0092a19bab16',
        'extraction_point': 'Main.pou/Code.st 环形字节缓冲填充（255 计数回绕 + 2044 索引回绕 + TO_BYTE 截断）',
        'signature': 'iCount_Int:INT, iArrIndex:INT -> Out_Arr_Byte_2044:ARRAY[0..2043] OF BYTE',
        'loc': 14, 'dialect': [],
        'defense_gaps': [
            '缓冲长度 2044 硬编码，未按 ARRAY 上界参数化，改长即越界',
            '写指针无 <0 / >上界 校验，仅靠回绕比较兜底',
            'TO_BYTE 直接截断无钳位，输入超 255 静默丢高位',
        ],
        'dedup': {'name': 'pass', 'fingerprint': 'new', 'semantic': 'new'},
        'priority': 1, 'fp': 'b8e3f38251c5ba89',
        'harvested_at': '2026-11-25T13:06:30+08:00', 'code_excerpt': None,
        'note': '环形缓冲填充骨架（DL_MathData 数据搬运件）；可改写，须保留 MIT 版权声明进 NOTICE',
        'provenance': {'mode': 'rewrite', 'license_verified_by': LICV, 'repo': DDS_P, 'round': 'R92', 'channel': CH},
    },
]
rows += new

with io.open(ROOT, 'w', encoding='utf-8') as f:
    for r in rows:
        f.write(json.dumps(r, ensure_ascii=False) + '\n')

valid = [r for r in rows if r.get('status') != 'dropped']
print('after:', len(rows), 'valid:', len(valid))
print('tier(all):', collections.Counter(r.get('tier') for r in rows))
print('tier(valid):', collections.Counter(r.get('tier') for r in valid))
print('R92 added green:', sum(1 for r in rows if r.get('round') == 'R92' and r.get('status') != 'dropped'))
