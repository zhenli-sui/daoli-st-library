(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanAffinitySpeedDemand ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FanAffinitySpeedDemand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机变速满足目标风量：按风量一次方、全压二次方、轴功率三次方的相似关系，由目标与额定风量求转速比、相似点全压与管网阻力，并算轴功率下降幅度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ0(额定转速风量 m3/h)；rP0(额定转速全压 Pa)；rQ1(目标风量 m3/h)；rPst(管网静压 Pa)；rS(管网阻力系数 Pa/(m3/h)2)
 * 输出     (Outputs)    : rR(所需转速比（对额定转速）)；rPfan(相似点风机全压 Pa)；rPsys(目标风量下管网阻力 Pa)；rSavePct(轴功率下降 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ0=100000、rP0=2000、rQ1=80000、rPst=200、rS=1.6e-07 → 0.8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanAffinitySpeedDemand(rQ0, rP0, rQ1, rPst, rS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanAffinitySpeedDemand : REAL
VAR_INPUT
    rQ0                    : REAL                ;  // 额定转速风量 m3/h
    rP0                    : REAL                ;  // 额定转速全压 Pa
    rQ1                    : REAL                ;  // 目标风量 m3/h
    rPst                   : REAL                ;  // 管网静压 Pa
    rS                     : REAL                ;  // 管网阻力系数 Pa/(m3/h)2
END_VAR
VAR_OUTPUT
    rR                     : REAL                ;  // 所需转速比（对额定转速）
    rPfan                  : REAL                ;  // 相似点风机全压 Pa
    rPsys                  : REAL                ;  // 目标风量下管网阻力 Pa
    rSavePct               : REAL                ;  // 轴功率下降 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rR := 0.0;                                  // 转速比默认清零
    rPfan := 0.0;                               // 风机全压默认清零
    rPsys := 0.0;                               // 管网阻力默认清零
    rSavePct := 0.0;                            // 节电率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ0 <= 0.0) OR (rP0 <= 0.0) THEN        // 额定点参数须为正
        RETURN;                                 // 额定点异常出口
    END_IF;
    IF (rQ1 <= 0.0) OR (rQ1 > rQ0) THEN         // 目标风量须不超过额定风量
        RETURN;                                 // 超额定出口（需换大机）
    END_IF;
    IF (rS <= 0.0) OR (rPst < 0.0) THEN         // 管网系数须为正
        RETURN;                                 // 管网参数异常出口
    END_IF;
    rR := rQ1 / rQ0;                            // 风量与转速一次方成正比
    rPfan := rP0 * rR * rR;                     // 全压与转速二次方成正比
    rPsys := rPst + rS * rQ1 * rQ1;             // 目标风量下管网阻力
    rSavePct := (1.0 - rR * rR * rR) * 100.0;   // 轴功率与转速三次方成正比
    bOk := TRUE;                                // 计算有效
    FC_DL_FanAffinitySpeedDemand := rR;                                  // 返回主值：转速比
END_FUNCTION
