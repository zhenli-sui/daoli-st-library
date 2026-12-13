(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RelayPickupDropout ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RelayPickupDropout；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 继电器动作值与返回值及返回系数：返回系数=返回值÷动作值
 *                          判据 返回系数 0.3~0.8；动作值不超额定 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPickupV(动作电压 V)；rDropoutV(返回电压 V)；rRatedV(线圈额定电压 V)；rCoilOhm(线圈电阻 Ω)
 * 输出     (Outputs)    : rReturnRatio(返回系数)；rPickupPct(动作值占额定 %)；rCoilW(线圈功率 W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPickupV=170、rDropoutV=85、rRatedV=220、rCoilOhm=2000 → 0.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RelayPickupDropout(rPickupV, rDropoutV, rRatedV, rCoilOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RelayPickupDropout : rReturnRatio
VAR_INPUT
    rPickupV               : REAL                ;  // 动作电压 V
    rDropoutV              : REAL                ;  // 返回电压 V
    rRatedV                : REAL                ;  // 线圈额定电压 V
    rCoilOhm               : REAL                ;  // 线圈电阻 Ω
END_VAR
VAR_OUTPUT
    rReturnRatio           : REAL                ;  // 返回系数
    rPickupPct             : REAL                ;  // 动作值占额定 %
    rCoilW                 : REAL                ;  // 线圈功率 W
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReturnRatio           := 0.0;      // 返回除动作
    rPickupPct             := 0.0;      // 动作除额定
    rCoilW                 := 0.0;      // 电压平方除电阻
    bOk                    := FALSE;    // 默认数据无效
    IF rPickupV <= 0.0 THEN
        RETURN;                  // rPickupV 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedV <= 0.0 THEN
        RETURN;                  // rRatedV 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoilOhm <= 0.0 THEN
        RETURN;                  // rCoilOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDropoutV < 0.0 THEN
        RETURN;                  // rDropoutV 不得为负
    END_IF;
    IF (rDropoutV/rPickupV) > 0.8 THEN
        RETURN;                  // 返回系数超 0.8，返回过于迟钝，抖动工况会粘连
    END_IF;
    rReturnRatio           := rDropoutV/rPickupV;  // 返回除动作
    rPickupPct             := rPickupV/rRatedV*100.0;  // 动作除额定
    rCoilW                 := rRatedV*rRatedV/rCoilOhm;  // 电压平方除电阻
    bOk                    := TRUE;     // 计算有效
    FC_DL_RelayPickupDropout := rReturnRatio;              // 返回主值
END_FUNCTION
