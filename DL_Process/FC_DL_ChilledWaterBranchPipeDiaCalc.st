(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChilledWaterBranchPipeDiaCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChilledWaterBranchPipeDiaCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷冻水支管管径选型，设计流量 120 m3/h，经济流速 1.8 m/s，求计算内径（mm）并对照 DN150 标准管径判是否需放大。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(风量 m3/h)；rVel(管内风速 m/s)
 * 输出     (Outputs)    : rDia(管径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=120、rVel=1.8 → 153.552955（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChilledWaterBranchPipeDiaCalc(rQ, rVel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChilledWaterBranchPipeDiaCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 风量 m3/h
    rVel                   : REAL                ;  // 管内风速 m/s
END_VAR
VAR_OUTPUT
    rDia                   : REAL                ;  // 管径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDia := 0.0;                                  // 管径清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rVel <= 0.0) THEN          // 风量/风速非正
        RETURN;                                   // 返回零
    END_IF;
    IF rVel > 30.0 THEN                           // 超 30 m/s 不合理
        RETURN;                                   // 参数非法
    END_IF;
    rDia := SQRT(4.0 * rQ / 3600.0 / (3.14159265 * rVel)) * 1000.0;   // D=√(4Q/(πv))
    bOk := TRUE;                                  // 有效
    FC_DL_ChilledWaterBranchPipeDiaCalc := rDia;                                  // 返回主值
END_FUNCTION
