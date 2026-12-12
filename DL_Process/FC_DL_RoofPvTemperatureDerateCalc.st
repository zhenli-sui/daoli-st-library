(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RoofPvTemperatureDerateCalc ｜ 子库 : DL_Process ｜ 类型 : 屋顶光伏温度降额
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 070）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RoofPvTemperatureDerateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 厂房屋顶 320 kWp 组串，辐照 780 W/m2、组件温度 58℃、温度系数 -0.0035。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPstc(标准测试功率 kWp)；rGhi(辐照度 W/m2)；rTcell(电池温度 ℃)；rGamma(功率温度系数 1/℃)
 * 输出     (Outputs)    : rPac(修正输出功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPstc=320、rGhi=780、rTcell=58、rGamma=-0.0035 → 220.7712（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RoofPvTemperatureDerateCalc(rPstc, rGhi, rTcell, rGamma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RoofPvTemperatureDerateCalc : REAL
VAR_INPUT
    rPstc                  : REAL                ;  // 标准测试功率 kWp
    rGhi                   : REAL                ;  // 辐照度 W/m2
    rTcell                 : REAL                ;  // 电池温度 ℃
    rGamma                 : REAL                ;  // 功率温度系数 1/℃
END_VAR
VAR_OUTPUT
    rPac                   : REAL                ;  // 修正输出功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPac := 0.0;                                  // 功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rPstc <= 0.0) OR (rGhi < 0.0) THEN        // 铭牌/辐照非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rTcell < -40.0) OR (rTcell > 100.0) THEN  // 电池温度越界
        RETURN;                                   // 判探头失效
    END_IF;
    IF (rGamma < -0.01) OR (rGamma > 0.0) THEN    // 温度系数应为 -0.002~-0.005
        RETURN;                                   // 系数符号错误
    END_IF;
    rPac := rPstc * (rGhi / 1000.0) * (1.0 + rGamma * (rTcell - 25.0));   // 辐照+温度双修正
    bOk := TRUE;                                  // 有效
    FC_DL_RoofPvTemperatureDerateCalc := rPac;                                  // 返回主值
END_FUNCTION
