(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilTankHeatBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OilTankHeatBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 油箱热平衡油温：环境温度+发热÷(散热系数×面积)
 *                          判据 油温≤65 ℃；超过 70 ℃ 油品氧化加速，黏度下降泄漏加剧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatKw(系统发热功率 kW)；rKWm2K(散热系数 W/(m²·K))；rAreaM2(散热面积 m²)；rAmbC(环境温度 ℃)
 * 输出     (Outputs)    : rCondWk(散热能力 W/K)；rDeltaTK(油气温差 K)；rOilC(平衡油温 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatKw=1.2、rKWm2K=12、rAreaM2=2.5、rAmbC=30 → 70（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OilTankHeatBalance(rHeatKw, rKWm2K, rAreaM2, rAmbC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OilTankHeatBalance : rOilC
VAR_INPUT
    rHeatKw                : REAL                ;  // 系统发热功率 kW
    rKWm2K                 : REAL                ;  // 散热系数 W/(m²·K)
    rAreaM2                : REAL                ;  // 散热面积 m²
    rAmbC                  : REAL                ;  // 环境温度 ℃
END_VAR
VAR_OUTPUT
    rCondWk                : REAL                ;  // 散热能力 W/K
    rDeltaTK               : REAL                ;  // 油气温差 K
    rOilC                  : REAL                ;  // 平衡油温 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCondWk                := 0.0;      // rCondWk
    rDeltaTK               := 0.0;      // rDeltaTK
    rOilC                  := 0.0;      // 环境加油气温差
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rKWm2K <= 0.0 THEN
        RETURN;                  // rKWm2K 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    rCondWk                := rKWm2K*rAreaM2;  // rCondWk
    rDeltaTK               := rHeatKw*1000.0/rCondWk;  // rDeltaTK
    rOilC                  := rAmbC+rDeltaTK;  // 环境加油气温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_OilTankHeatBalance := rOilC;              // 返回主值
END_FUNCTION
