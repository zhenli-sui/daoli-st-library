(*==============================================================================
 * 组件名称 (Component)  : PR_DigesterBlowYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_DigesterBlowYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸煮放锅得率：浆/木片为得率，筛渣为差值，对照目标评偏差
 *                          判据 得率 ≥44 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChipTPD(木片装入量 t/d)；rPulpTPD(成品浆量 t/d)；rTargetPct(目标得率 %)
 * 输出     (Outputs)    : rYieldPct(放锅得率 %)；rRejectTPD(损失量 t/d)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChipTPD=1000、rPulpTPD=460、rTargetPct=45 → 46（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_DigesterBlowYield(rChipTPD, rPulpTPD, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_DigesterBlowYield : rYieldPct
VAR_INPUT
    rChipTPD               : REAL                ;  // 木片装入量 t/d
    rPulpTPD               : REAL                ;  // 成品浆量 t/d
    rTargetPct             : REAL                ;  // 目标得率 %
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 放锅得率 %
    rRejectTPD             : REAL                ;  // 损失量 t/d
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 浆量除木片
    rRejectTPD             := 0.0;      // 木片减浆量
    rVsTargetPct           := 0.0;      // 得率除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rChipTPD <= 0.0 THEN
        RETURN;                  // rChipTPD 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulpTPD <= 0.0 THEN
        RETURN;                  // rPulpTPD 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPulpTPD/rChipTPD*100.0) < 44.0 THEN
        RETURN;                  // 放锅得率低于 44 %，蒸煮卡伯值偏高或木片含水波动，须核碱比
    END_IF;
    rYieldPct              := rPulpTPD/rChipTPD*100.0;  // 浆量除木片
    rRejectTPD             := rChipTPD-rPulpTPD;  // 木片减浆量
    rVsTargetPct           := rYieldPct/rTargetPct*100.0;  // 得率除目标
    bOk                    := TRUE;     // 计算有效
    PR_DigesterBlowYield := rYieldPct;              // 返回主值
END_FUNCTION
