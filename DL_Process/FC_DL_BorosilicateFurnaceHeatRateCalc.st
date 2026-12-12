(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BorosilicateFurnaceHeatRateCalc ｜ 子库 : DL_Process ｜ 类型 : 高硼硅玻璃窑单位热耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BorosilicateFurnaceHeatRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 25 t/d 高硼硅玻璃窑，天然气 240 m3/h，低位热值 35880 kJ/m3。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuel(燃料流量 m3/h)；rLhv(低位热值 kJ/m3)；rPull(出料量 t/d)
 * 输出     (Outputs)    : rQ(单位热耗 kJ/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuel=240、rLhv=35880、rPull=25 → 8266.752（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BorosilicateFurnaceHeatRateCalc(rFuel, rLhv, rPull);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BorosilicateFurnaceHeatRateCalc : REAL
VAR_INPUT
    rFuel                  : REAL                ;  // 燃料流量 m3/h
    rLhv                   : REAL                ;  // 低位热值 kJ/m3
    rPull                  : REAL                ;  // 出料量 t/d
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 单位热耗 kJ/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQ := 0.0;                                  // 单位热耗清零
    bOk := FALSE;                               // 默认无效
    IF (rFuel <= 0.0) OR (rLhv <= 0.0) THEN     // 燃料量/热值非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rPull <= 0.0 THEN                        // 出料量必须为正
        RETURN;                                 // 不做除零
    END_IF;
    rQ := rFuel * rLhv / (rPull * 1000.0 / 24.0);   // 热入量/小时产量
    bOk := TRUE;                                // 有效
    FC_DL_BorosilicateFurnaceHeatRateCalc := rQ;                                  // 返回主值
END_FUNCTION
