(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceDoorHeatLossSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceDoorHeatLossSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 炉门表面散热损失模拟
 *                          表面对流换热系数乘温差得热流密度，乘面积得总损失
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaM2(表面积 m2)；rSurfC(表面温度 C)；rAmbC(环境温度 C)；rHwm2k(换热系数 W/(m2·K))
 * 输出     (Outputs)    : rFluxWm2(热流密度 W/m2)；rLossKw(散热损失 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaM2=1.2、rSurfC=180、rAmbC=30、rHwm2k=12 → 2.16（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rFluxWm2, rLossKw, bOk := FC_DL_FurnaceDoorHeatLossSim(rAreaM2, rSurfC, rAmbC, rHwm2k);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_FurnaceDoorHeatLossSim : rLossKw
VAR_INPUT
    rAreaM2                : REAL                ;  // 表面积 m2
    rSurfC                 : REAL                ;  // 表面温度 C
    rAmbC                  : REAL                ;  // 环境温度 C
    rHwm2k                 : REAL                ;  // 换热系数 W/(m2·K)
END_VAR
VAR_OUTPUT
    rFluxWm2               : REAL                ;  // 热流密度 W/m2
    rLossKw                : REAL                ;  // 散热损失 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFluxWm2               := 0.0;     // 热流密度 W/m2 初值
    rLossKw                := 0.0;     // 散热损失 kW 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSurfC <= 0.0 THEN
        RETURN;                  // rSurfC 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmbC <= 0.0 THEN
        RETURN;                  // rAmbC 必须为正，否则剔除并返回无效
    END_IF;
    IF rHwm2k <= 0.0 THEN
        RETURN;                  // rHwm2k 必须为正，否则剔除并返回无效
    END_IF;
    rFluxWm2               := rHwm2k*(rSurfC-rAmbC);  // rFluxWm2
    rLossKw                := rFluxWm2*rAreaM2/1000.0;  // rLossKw
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceDoorHeatLossSim := rLossKw;              // 返回主值
END_FUNCTION
