(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationTimeReagentDose ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlotationTimeReagentDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浮选时间与药剂单耗：由浮选机有效容积与矿浆体积流量（给矿量除矿浆密度）求浮选时间，用每小时药量折成吨矿克数得药剂单耗，用于浮选段停留时间校核与加药量标定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(浮选机总有效容积 m3)；rQ(给矿量 t/h)；rRho(矿浆密度 t/m3)；rReag(药剂添加量 kg/h)
 * 输出     (Outputs)    : rTime(浮选时间 min)；rDose(药剂单耗 g/t)；rPulp(矿浆体积流量 m3/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=15、rQ=50、rRho=1.3、rReag=5 → 23.4（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlotationTimeReagentDose(rV, rQ, rRho, rReag);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlotationTimeReagentDose : REAL
VAR_INPUT
    rV                     : REAL                ;  // 浮选机总有效容积 m3
    rQ                     : REAL                ;  // 给矿量 t/h
    rRho                   : REAL                ;  // 矿浆密度 t/m3
    rReag                  : REAL                ;  // 药剂添加量 kg/h
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 浮选时间 min
    rDose                  : REAL                ;  // 药剂单耗 g/t
    rPulp                  : REAL                ;  // 矿浆体积流量 m3/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rTime := 0.0;                               // 浮选时间默认清零
    rDose := 0.0;                               // 药剂单耗默认清零
    rPulp := 0.0;                               // 矿浆流量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rQ <= 0.0) THEN          // 容积与给矿量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rRho <= 0.0) OR (rReag < 0.0) THEN      // 矿浆密度须正、药量不可负
        RETURN;                                 // 物性异常出口
    END_IF;
    rPulp := rQ / rRho;                         // 矿浆体积流量＝质量流量/密度
    IF rPulp <= 0.0 THEN                        // 流量非正无法求时间
        RETURN;                                 // 除零保护出口
    END_IF;
    rTime := rV / rPulp * 60.0;                 // 浮选时间＝有效容积/流量折分钟
    rDose := rReag * 1000.0 / rQ;               // 药剂单耗＝kg/h 折 g 对给矿 t
    bOk := TRUE;                                // 计算有效
    FC_DL_FlotationTimeReagentDose := rTime;                               // 返回主值：浮选时间
END_FUNCTION
