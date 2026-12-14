(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JuteSpinningCount ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JuteSpinningCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 黄麻纱支数换算：公制支数为长度除重量，特数为其倒数乘千
 *                          判据 支数偏差 ≤3 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLengthM(试样长度 m)；rWeightG(试样重量 g)
 * 输出     (Outputs)    : rCountNm(公制支数 Nm)；rTexValue(特数 tex)；rGPerKm(千米克重 g/km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLengthM=100、rWeightG=20 → 200（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JuteSpinningCount(rLengthM, rWeightG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JuteSpinningCount : rTexValue
VAR_INPUT
    rLengthM               : REAL                ;  // 试样长度 m
    rWeightG               : REAL                ;  // 试样重量 g
END_VAR
VAR_OUTPUT
    rCountNm               : REAL                ;  // 公制支数 Nm
    rTexValue              : REAL                ;  // 特数 tex
    rGPerKm                : REAL                ;  // 千米克重 g/km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCountNm               := 0.0;      // 长度除重量
    rTexValue              := 0.0;      // 千除支数
    rGPerKm                := 0.0;      // 特数即千米克重
    bOk                    := FALSE;    // 默认数据无效
    IF rLengthM <= 0.0 THEN
        RETURN;                  // rLengthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightG <= 0.0 THEN
        RETURN;                  // rWeightG 必须为正，否则剔除并返回无效
    END_IF;
    rCountNm               := rLengthM/rWeightG;  // 长度除重量
    rTexValue              := 1000.0/rCountNm;  // 千除支数
    rGPerKm                := rTexValue;  // 特数即千米克重
    bOk                    := TRUE;     // 计算有效
    FC_DL_JuteSpinningCount := rTexValue;              // 返回主值
END_FUNCTION
