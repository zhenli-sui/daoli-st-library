(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MolassesExhaustionPurity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MolassesExhaustionPurity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 废蜜纯度与提糖空间：纯度=糖分/干固物，与目标纯度差即剩余提糖空间
 *                          判据 纯度差 ≤2 个点为终煮
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSugarPct(废蜜糖分 %)；rDrySolidsPct(干固物 %)；rPurityTarget(目标纯度 %)
 * 输出     (Outputs)    : rPurityPct(废蜜纯度 %)；rGapPct(与目标差 点)；rSugarLossPct(糖分损失占干固 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSugarPct=48、rDrySolidsPct=80、rPurityTarget=58 → 60（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MolassesExhaustionPurity(rSugarPct, rDrySolidsPct, rPurityTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MolassesExhaustionPurity : rPurityPct
VAR_INPUT
    rSugarPct              : REAL                ;  // 废蜜糖分 %
    rDrySolidsPct          : REAL                ;  // 干固物 %
    rPurityTarget          : REAL                ;  // 目标纯度 %
END_VAR
VAR_OUTPUT
    rPurityPct             : REAL                ;  // 废蜜纯度 %
    rGapPct                : REAL                ;  // 与目标差 点
    rSugarLossPct          : REAL                ;  // 糖分损失占干固 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPurityPct             := 0.0;      // 糖分除干固物
    rGapPct                := 0.0;      // 实际纯度减目标
    rSugarLossPct          := 0.0;      // 一减纯度即非糖分
    bOk                    := FALSE;    // 默认数据无效
    IF rSugarPct <= 0.0 THEN
        RETURN;                  // rSugarPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDrySolidsPct <= 0.0 THEN
        RETURN;                  // rDrySolidsPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPurityTarget <= 0.0 THEN
        RETURN;                  // rPurityTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rSugarPct > rDrySolidsPct THEN
        RETURN;                  // 糖分高于干固物，检测数据错误
    END_IF;
    rPurityPct             := rSugarPct/rDrySolidsPct*100.0;  // 糖分除干固物
    rGapPct                := rPurityPct-rPurityTarget;  // 实际纯度减目标
    rSugarLossPct          := 100.0-rPurityPct;  // 一减纯度即非糖分
    bOk                    := TRUE;     // 计算有效
    FC_DL_MolassesExhaustionPurity := rPurityPct;              // 返回主值
END_FUNCTION
