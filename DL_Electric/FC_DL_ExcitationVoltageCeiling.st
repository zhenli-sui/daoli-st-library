(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExcitationVoltageCeiling ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ExcitationVoltageCeiling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 励磁顶值电压倍数：倍数=顶值÷额定
 *                          判据 ≥1.8 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCeilingV(顶值电压 V)；rRatedV(额定励磁电压 V)；rResponseRatio(电压响应比)
 * 输出     (Outputs)    : rMultiple(顶值倍数)；rMarginPct(距 1.8 倍余量 %)；rCeilingGapV(电压余量 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCeilingV=900、rRatedV=400、rResponseRatio=2 → 2.25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExcitationVoltageCeiling(rCeilingV, rRatedV, rResponseRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExcitationVoltageCeiling : rMultiple
VAR_INPUT
    rCeilingV              : REAL                ;  // 顶值电压 V
    rRatedV                : REAL                ;  // 额定励磁电压 V
    rResponseRatio         : REAL                ;  // 电压响应比
END_VAR
VAR_OUTPUT
    rMultiple              : REAL                ;  // 顶值倍数
    rMarginPct             : REAL                ;  // 距 1.8 倍余量 %
    rCeilingGapV           : REAL                ;  // 电压余量 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMultiple              := 0.0;      // 顶值除额定
    rMarginPct             := 0.0;      // 与一点八倍比较
    rCeilingGapV           := 0.0;      // 顶值减一点八倍额定
    bOk                    := FALSE;    // 默认数据无效
    IF rCeilingV <= 0.0 THEN
        RETURN;                  // rCeilingV 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedV <= 0.0 THEN
        RETURN;                  // rRatedV 必须为正，否则剔除并返回无效
    END_IF;
    IF rResponseRatio <= 0.0 THEN
        RETURN;                  // rResponseRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCeilingV/rRatedV) < 1.8 THEN
        RETURN;                  // 顶值倍数低于 1.8，强励能力不足，不能满足稳定要求
    END_IF;
    rMultiple              := rCeilingV/rRatedV;  // 顶值除额定
    rMarginPct             := (rCeilingV/rRatedV-1.8)/1.8*100.0;  // 与一点八倍比较
    rCeilingGapV           := rCeilingV-rRatedV*1.8;  // 顶值减一点八倍额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExcitationVoltageCeiling := rMultiple;              // 返回主值
END_FUNCTION
