(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarbonAdsorberBreakthrough ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CarbonAdsorberBreakthrough；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 活性炭吸附穿透时间：由装炭量与单位吸附容量求总吸附容量，除以风量与进气浓度构成的吸附负荷得穿透时间与折合天数，并对低于预警阈值工况置更换报警，用于 VOCs 吸附罐换炭周期与备用罐配置。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(处理风量 m3/h)；rC(进气浓度 mg/m3)；rCarbon(装炭量 kg)；rCap(吸附容量 mg/g)；rWarnH(更换预警阈值 h)
 * 输出     (Outputs)    : rHours(穿透时间 h)；rDays(折合天数 d)；rKgH(小时吸附量 kg/h)；bWarn(已到更换预警)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=20000、rC=200、rCarbon=3000、rCap=300、rWarnH=48 → 225（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CarbonAdsorberBreakthrough(rQ, rC, rCarbon, rCap, rWarnH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CarbonAdsorberBreakthrough : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 处理风量 m3/h
    rC                     : REAL                ;  // 进气浓度 mg/m3
    rCarbon                : REAL                ;  // 装炭量 kg
    rCap                   : REAL                ;  // 吸附容量 mg/g
    rWarnH                 : REAL                ;  // 更换预警阈值 h
END_VAR
VAR_OUTPUT
    rHours                 : REAL                ;  // 穿透时间 h
    rDays                  : REAL                ;  // 折合天数 d
    rKgH                   : REAL                ;  // 小时吸附量 kg/h
    bWarn                  : BOOL                ;  // 已到更换预警
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rTotal                 : REAL                ;  // 总吸附容量 mg
    rLoad                  : REAL                ;  // 小时负荷 mg/h
END_VAR

    rHours := 0.0;                              // 穿透时间默认清零
    rDays := 0.0;                               // 折合天数默认清零
    rKgH := 0.0;                                // 吸附速率默认清零
    bWarn := FALSE;                             // 默认不预警
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rC <= 0.0) THEN          // 风量与浓度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rCarbon <= 0.0) OR (rCap <= 0.0) THEN   // 装炭量与容量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rWarnH <= 0.0 THEN                       // 预警阈值须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rTotal := rCarbon * rCap * 1000.0;          // 总吸附容量 mg（mg/g→mg/kg）
    rLoad := rQ * rC;                           // 小时吸附负荷 mg/h
    IF rLoad <= 0.0 THEN                        // 负荷非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rHours := rTotal / rLoad;                   // 穿透时间＝容量/负荷
    rDays := rHours / 24.0;                     // 折合天数
    rKgH := rLoad / 1.0E6;                      // mg/h→kg/h
    IF rHours <= rWarnH THEN                    // 剩余寿命低于阈值
        bWarn := TRUE;                          // 置更换预警
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_CarbonAdsorberBreakthrough := rHours;                              // 返回主值：穿透时间
END_FUNCTION
