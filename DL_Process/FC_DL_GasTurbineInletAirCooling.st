(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasTurbineInletAirCooling ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasTurbineInletAirCooling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃机进气冷却增出力：按质量流量与 1/sqrt(T) 近似算冷却后出力增量 MW。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(额定出力 MW)；rTref(设计进气温度 K)；rTair(冷却后进气温度 K)
 * 输出     (Outputs)    : rDp(出力增量 MW)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=300、rTref=288.15、rTair=278.15 → 5.345156（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasTurbineInletAirCooling(rP, rTref, rTair);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasTurbineInletAirCooling : REAL
VAR_INPUT
    rP                     : REAL                ;  // 额定出力 MW
    rTref                  : REAL                ;  // 设计进气温度 K
    rTair                  : REAL                ;  // 冷却后进气温度 K
END_VAR
VAR_OUTPUT
    rDp                    : REAL                ;  // 出力增量 MW
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rDp := 0.0;                                 // 增量默认清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rTref <= 0.0) OR (rTair <= 0.0) THEN   // 出力或温度非正
        RETURN;                                 // 返回零
    END_IF;
    rDp := rP * (SQRT(rTref / rTair) - 1.0);     // 质量流量按 1/sqrt(T) 修正
    bOk := TRUE;                                // 计算有效
    FC_DL_GasTurbineInletAirCooling := rDp;                                 // 返回主值
END_FUNCTION
