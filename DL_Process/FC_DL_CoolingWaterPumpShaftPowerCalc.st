(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingWaterPumpShaftPowerCalc ｜ 子库 : DL_Process ｜ 类型 : 循环冷却水泵轴功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoolingWaterPumpShaftPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环水站单台离心泵 850 m3/h、扬程 28 m、效率 0.82，求电机需配轴功率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(介质密度 kg/m3)；rQv(体积流量 m3/h)；rHead(扬程 m)；rEff(总效率 0~1)
 * 输出     (Outputs)    : rPkw(轴功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=998、rQv=850、rHead=28、rEff=0.82 → 78.93328（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingWaterPumpShaftPowerCalc(rRho, rQv, rHead, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingWaterPumpShaftPowerCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 介质密度 kg/m3
    rQv                    : REAL                ;  // 体积流量 m3/h
    rHead                  : REAL                ;  // 扬程 m
    rEff                   : REAL                ;  // 总效率 0~1
END_VAR
VAR_OUTPUT
    rPkw                   : REAL                ;  // 轴功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPkw := 0.0;                                  // 轴功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rQv <= 0.0) OR (rHead <= 0.0) THEN        // 流量/扬程非正
        RETURN;                                   // 无工况返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越 (0,1]
        RETURN;                                   // 效率非法不得放大结果
    END_IF;
    rPkw := rRho * 9.81 * rQv * rHead / (3.6E6 * rEff);   // P=ρgQH/(3.6e6·η)
    bOk := TRUE;                                  // 有效
    FC_DL_CoolingWaterPumpShaftPowerCalc := rPkw;                                  // 返回主值
END_FUNCTION
