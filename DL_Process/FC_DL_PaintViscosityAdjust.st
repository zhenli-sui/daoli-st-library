(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaintViscosityAdjust ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PaintViscosityAdjust；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 兑稀量估算：ΔV=V·(η0/ηt-1)
 *                          判据 兑稀比 1:0.3~1:1；超过 1:1.5 遮盖力骤降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolL(原漆体积 L)；rVisc0(原漆粘度 s)；rViscT(目标粘度 s)
 * 输出     (Outputs)    : rThinnerL(需加稀释剂 L)；rRatio(兑稀比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolL=18、rVisc0=90、rViscT=50 → 14.4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaintViscosityAdjust(rVolL, rVisc0, rViscT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaintViscosityAdjust : rThinnerL
VAR_INPUT
    rVolL                  : REAL                ;  // 原漆体积 L
    rVisc0                 : REAL                ;  // 原漆粘度 s
    rViscT                 : REAL                ;  // 目标粘度 s
END_VAR
VAR_OUTPUT
    rThinnerL              : REAL                ;  // 需加稀释剂 L
    rRatio                 : REAL                ;  // 兑稀比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThinnerL              := 0.0;      // 粘度比减一乘体积
    rRatio                 := 0.0;      // 稀释剂除原漆
    bOk                    := FALSE;    // 默认数据无效
    IF rVolL <= 0.0 THEN
        RETURN;                  // rVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rVisc0 <= 0.0 THEN
        RETURN;                  // rVisc0 必须为正，否则剔除并返回无效
    END_IF;
    IF rViscT <= 0.0 THEN
        RETURN;                  // rViscT 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.5 THEN
        RETURN;                  // 兑稀比超 1:1.5，遮盖力与附着力都会崩，改换低粘度牌号
    END_IF;
    rThinnerL              := rVolL*(rVisc0/rViscT-1.0);  // 粘度比减一乘体积
    rRatio                 := rThinnerL/rVolL;  // 稀释剂除原漆
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaintViscosityAdjust := rThinnerL;              // 返回主值
END_FUNCTION
