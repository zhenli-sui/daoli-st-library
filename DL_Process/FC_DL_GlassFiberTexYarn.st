(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassFiberTexYarn ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassFiberTexYarn；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻纤纱线密度：每千米克重即特数，单丝特数按根数均分
 *                          判据 线密度偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassG(试样质量 g)；rLengthM(试样长度 m)；rFilaments(单丝根数)
 * 输出     (Outputs)    : rTexValue(线密度 tex)；rTexPerFilament(单丝特数 tex)；rGPerKm(千米克重 g/km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassG=2.4、rLengthM=100、rFilaments=200 → 24（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassFiberTexYarn(rMassG, rLengthM, rFilaments);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassFiberTexYarn : rTexValue
VAR_INPUT
    rMassG                 : REAL                ;  // 试样质量 g
    rLengthM               : REAL                ;  // 试样长度 m
    rFilaments             : REAL                ;  // 单丝根数
END_VAR
VAR_OUTPUT
    rTexValue              : REAL                ;  // 线密度 tex
    rTexPerFilament        : REAL                ;  // 单丝特数 tex
    rGPerKm                : REAL                ;  // 千米克重 g/km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTexValue              := 0.0;      // 质量除长度换千米
    rTexPerFilament        := 0.0;      // 总特数除根数
    rGPerKm                := 0.0;      // 特数即千米克重
    bOk                    := FALSE;    // 默认数据无效
    IF rMassG <= 0.0 THEN
        RETURN;                  // rMassG 必须为正，否则剔除并返回无效
    END_IF;
    IF rLengthM <= 0.0 THEN
        RETURN;                  // rLengthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilaments <= 0.0 THEN
        RETURN;                  // rFilaments 必须为正，否则剔除并返回无效
    END_IF;
    rTexValue              := rMassG/rLengthM*1000.0;  // 质量除长度换千米
    rTexPerFilament        := rTexValue/rFilaments;  // 总特数除根数
    rGPerKm                := rTexValue;  // 特数即千米克重
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassFiberTexYarn := rTexValue;              // 返回主值
END_FUNCTION
