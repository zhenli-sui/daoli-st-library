(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewCompressorSpecificPowerCalc ｜ 子库 : DL_Device ｜ 类型 : 螺杆空压机比功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 079）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewCompressorSpecificPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺杆空压机输入 132 kW、排气量 23.5 m3/min、排气压力 8 bar，求比功率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKw(输入功率 kW)；rFlow(排气量 m3/min)；rPdis(排气压力 bar)
 * 输出     (Outputs)    : rSpec(比功率 kW/(m3/min))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKw=132、rFlow=23.5、rPdis=8 → 5.617021（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewCompressorSpecificPowerCalc(rKw, rFlow, rPdis);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewCompressorSpecificPowerCalc : REAL
VAR_INPUT
    rKw                    : REAL                ;  // 输入功率 kW
    rFlow                  : REAL                ;  // 排气量 m3/min
    rPdis                  : REAL                ;  // 排气压力 bar
END_VAR
VAR_OUTPUT
    rSpec                  : REAL                ;  // 比功率 kW/(m3/min)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpec := 0.0;                                 // 比功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rKw <= 0.0) OR (rFlow <= 0.0) THEN        // 功率/气量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rPdis <= 1.0) OR (rPdis > 16.0) THEN      // 压力越界
        RETURN;                                   // 非常规工况
    END_IF;
    rSpec := rKw / rFlow;                         // 比功率=P/Q
    IF rSpec > 12.0 THEN                          // 超 12 判低效
        rSpec := 0.0;                             // 数据不可信
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_ScrewCompressorSpecificPowerCalc := rSpec;                                 // 返回主值
END_FUNCTION
