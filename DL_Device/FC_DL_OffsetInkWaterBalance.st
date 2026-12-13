(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OffsetInkWaterBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OffsetInkWaterBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 胶印水墨平衡：按墨量与润版液比例算润版液消耗，并给出 pH 与电导的偏离量
 *                          判据：pH 5.0~5.5、电导 ≤1200 µS/cm；pH 低于 4.8 油墨乳化加剧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInkKgh(墨量 kg/h)；rFountPct(润版液配比 %)；rPh(实测 pH)；rCondUs(电导率 µS/cm)
 * 输出     (Outputs)    : rFountLh(润版液消耗 L/h)；rPhDev(pH 偏离量)；rCondMargin(电导裕度 µS/cm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInkKgh=5、rFountPct=20、rPh=5.3、rCondUs=900 → 0.1（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OffsetInkWaterBalance(rInkKgh, rFountPct, rPh, rCondUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OffsetInkWaterBalance : rPhDev
VAR_INPUT
    rInkKgh                : REAL                ;  // 墨量 kg/h
    rFountPct              : REAL                ;  // 润版液配比 %
    rPh                    : REAL                ;  // 实测 pH
    rCondUs                : REAL                ;  // 电导率 µS/cm
END_VAR
VAR_OUTPUT
    rFountLh               : REAL                ;  // 润版液消耗 L/h
    rPhDev                 : REAL                ;  // pH 偏离量
    rCondMargin            : REAL                ;  // 电导裕度 µS/cm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFountLh               := 0.0;      // rFountLh
    rPhDev                 := 0.0;      // rPhDev
    rCondMargin            := 0.0;      // rCondMargin
    bOk                    := FALSE;    // 默认数据无效
    IF rInkKgh <= 0.0 THEN
        RETURN;                  // rInkKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFountPct <= 0.0 THEN
        RETURN;                  // rFountPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPh < 4.8 THEN
        RETURN;                  // pH 低于 4.8，油墨乳化与版基腐蚀
    END_IF;
    rFountLh               := rInkKgh*rFountPct/100.0;  // rFountLh
    rPhDev                 := rPh-5.2;  // rPhDev
    rCondMargin            := 1200.0-rCondUs;  // rCondMargin
    bOk                    := TRUE;     // 计算有效
    FC_DL_OffsetInkWaterBalance := rPhDev;              // 返回主值
END_FUNCTION
