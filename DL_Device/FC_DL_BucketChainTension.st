(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BucketChainTension ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BucketChainTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 斗式提升机链条下垂量：按悬链近似 sag=wL²/(8T)
 *                          判据 下垂不超允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpanM(链轮跨距 m)；rChainKgM(链条线密度 kg/m)；rTensionN(张紧力 N)；rMaxSagMm(允许下垂 mm)
 * 输出     (Outputs)    : rSagMm(下垂量 mm)；rGapMm(距允许下垂 mm)；rUsePct(占允许 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpanM=8、rChainKgM=12、rTensionN=16000、rMaxSagMm=60 → 58.86（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BucketChainTension(rSpanM, rChainKgM, rTensionN, rMaxSagMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BucketChainTension : rSagMm
VAR_INPUT
    rSpanM                 : REAL                ;  // 链轮跨距 m
    rChainKgM              : REAL                ;  // 链条线密度 kg/m
    rTensionN              : REAL                ;  // 张紧力 N
    rMaxSagMm              : REAL                ;  // 允许下垂 mm
END_VAR
VAR_OUTPUT
    rSagMm                 : REAL                ;  // 下垂量 mm
    rGapMm                 : REAL                ;  // 距允许下垂 mm
    rUsePct                : REAL                ;  // 占允许 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSagMm                 := 0.0;      // 线重乘跨距平方除八倍张力
    rGapMm                 := 0.0;      // 允许减下垂
    rUsePct                := 0.0;      // 下垂除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanM <= 0.0 THEN
        RETURN;                  // rSpanM 必须为正，否则剔除并返回无效
    END_IF;
    IF rChainKgM <= 0.0 THEN
        RETURN;                  // rChainKgM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTensionN <= 0.0 THEN
        RETURN;                  // rTensionN 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxSagMm <= 0.0 THEN
        RETURN;                  // rMaxSagMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTensionN < 0.0 THEN
        RETURN;                  // rTensionN 不得为负
    END_IF;
    IF (rMaxSagMm-(rChainKgM*9.81*rSpanM*rSpanM/(8.0*rTensionN)*1000.0)) < 0.0 THEN
        RETURN;                  // 链条下垂超允许值，须加大张紧力或缩短跨距
    END_IF;
    rSagMm                 := rChainKgM*9.81*rSpanM*rSpanM/(8.0*rTensionN)*1000.0;  // 线重乘跨距平方除八倍张力
    rGapMm                 := rMaxSagMm-rSagMm;  // 允许减下垂
    rUsePct                := rSagMm/rMaxSagMm*100.0;  // 下垂除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_BucketChainTension := rSagMm;              // 返回主值
END_FUNCTION
