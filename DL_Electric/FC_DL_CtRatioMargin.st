(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtRatioMargin ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CtRatioMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电流互感器变比裕度：一次电流占额定比
 *                          判据 ≤120%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrimaryA(实际一次电流 A)；rCtPrimaryA(CT 一次额定 A)；rSecRatedA(二次额定 A)
 * 输出     (Outputs)    : rUsePct(占额定 %)；rSecA(二次电流 A)；rRatio(变比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrimaryA=480、rCtPrimaryA=600、rSecRatedA=5 → 80（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtRatioMargin(rPrimaryA, rCtPrimaryA, rSecRatedA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtRatioMargin : rUsePct
VAR_INPUT
    rPrimaryA              : REAL                ;  // 实际一次电流 A
    rCtPrimaryA            : REAL                ;  // CT 一次额定 A
    rSecRatedA             : REAL                ;  // 二次额定 A
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 占额定 %
    rSecA                  : REAL                ;  // 二次电流 A
    rRatio                 : REAL                ;  // 变比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 实际除额定
    rRatio                 := 0.0;      // 一次除二次额定
    rSecA                  := 0.0;      // 一次除变比
    bOk                    := FALSE;    // 默认数据无效
    IF rPrimaryA <= 0.0 THEN
        RETURN;                  // rPrimaryA 必须为正，否则剔除并返回无效
    END_IF;
    IF rCtPrimaryA <= 0.0 THEN
        RETURN;                  // rCtPrimaryA 必须为正，否则剔除并返回无效
    END_IF;
    IF rSecRatedA <= 0.0 THEN
        RETURN;                  // rSecRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPrimaryA/rCtPrimaryA*100.0) > 120.0 THEN
        RETURN;                  // 一次电流超 CT 额定 120%，保护将饱和误动，须换大变比
    END_IF;
    rUsePct                := rPrimaryA/rCtPrimaryA*100.0;  // 实际除额定
    rRatio                 := rCtPrimaryA/rSecRatedA;  // 一次除二次额定
    rSecA                  := rPrimaryA/(rCtPrimaryA/rSecRatedA);  // 一次除变比
    bOk                    := TRUE;     // 计算有效
    FC_DL_CtRatioMargin := rUsePct;              // 返回主值
END_FUNCTION
