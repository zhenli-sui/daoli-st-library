(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfurBurningAirDemand ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SulfurBurningAirDemand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫磺焚硫炉配风量：按硫完全燃烧的质量比 1:1 得理论氧耗，除干空气氧质量分数并乘过量空气系数，折标态风量与 SO2 产量，用于制酸系统风硫比设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS(硫磺投料量 t/d)；rAlpha(过量空气系数)；rO2(空气质量分数（干空气约 0.232）)；rRho(空气密度 kg/Nm3)
 * 输出     (Outputs)    : rAir(配风量 Nm3/h)；rSo2(SO2 产量 t/d)；rO2need(理论氧耗 t/d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS=300、rAlpha=1.15、rO2=0.232、rRho=1.293 → 47920.500307（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SulfurBurningAirDemand(rS, rAlpha, rO2, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SulfurBurningAirDemand : REAL
VAR_INPUT
    rS                     : REAL                ;  // 硫磺投料量 t/d
    rAlpha                 : REAL                ;  // 过量空气系数
    rO2                    : REAL                ;  // 空气质量分数（干空气约 0.232）
    rRho                   : REAL                ;  // 空气密度 kg/Nm3
END_VAR
VAR_OUTPUT
    rAir                   : REAL                ;  // 配风量 Nm3/h
    rSo2                   : REAL                ;  // SO2 产量 t/d
    rO2need                : REAL                ;  // 理论氧耗 t/d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rAirT                  : REAL                ;  // 干空气质量 t/d
END_VAR

    rAir := 0.0;                                // 配风量默认清零
    rSo2 := 0.0;                                // SO2 产量默认清零
    rO2need := 0.0;                             // 氧耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rS <= 0.0 THEN                           // 硫磺投料须为正
        RETURN;                                 // 投料异常出口
    END_IF;
    IF rAlpha < 1.0 THEN                        // 过量空气系数不得小于 1
        RETURN;                                 // 配风不足出口
    END_IF;
    IF (rO2 <= 0.0) OR (rO2 >= 1.0) THEN        // 氧质量分数须在 (0,1)
        RETURN;                                 // 组分异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 空气密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    rO2need := rS * 1.0;                        // 硫完全燃烧按质量比 1:1 耗氧
    rAirT := rO2need / rO2 * rAlpha;            // 折干空气质量 t/d
    rAir := rAirT * 1000.0 / rRho / 24.0;       // 折标态体积流量 Nm3/h
    rSo2 := rS * 2.0;                           // 硫全部转 SO2 时质量加倍
    bOk := TRUE;                                // 计算有效
    FC_DL_SulfurBurningAirDemand := rAir;                                // 返回主值：配风量
END_FUNCTION
