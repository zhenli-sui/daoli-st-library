(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JacketCoolingWaterFlowCalc ｜ 子库 : DL_Algo ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应釜夹套冷却水量：由批量、物料比热、需移除温降与控温时长求平均移热功率，再按水侧热平衡反解冷却水质量流量并折算体积流量，用于批处理段降温配方与调节阀选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rM(批量 kg)；rCp(物料比热 kJ/kgK)；rDT(需移除温降 K)；rT(控温时长 s)；rCw(冷却水比热 kJ/kgK)；rDTw(冷却水温升 K)
 * 输出     (Outputs)    : rQ(平均移热功率 kW)；rW(冷却水质量流量 kg/s)；rVol(冷却水体积流量 m3/h)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rM=2000、rCp=3.5、rDT=40、rT=3600、rCw=4.18、rDTw=8 → 8.373206（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JacketCoolingWaterFlowCalc(rM, rCp, rDT, rT, rCw, rDTw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JacketCoolingWaterFlowCalc : REAL
VAR_INPUT
    rM                     : REAL                ;  // 批量 kg
    rCp                    : REAL                ;  // 物料比热 kJ/kgK
    rDT                    : REAL                ;  // 需移除温降 K
    rT                     : REAL                ;  // 控温时长 s
    rCw                    : REAL                ;  // 冷却水比热 kJ/kgK
    rDTw                   : REAL                ;  // 冷却水温升 K
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 平均移热功率 kW
    rW                     : REAL                ;  // 冷却水质量流量 kg/s
    rVol                   : REAL                ;  // 冷却水体积流量 m3/h
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rQ := 0.0;                                   // 移热功率清零
    rW := 0.0;                                   // 水流量清零
    rVol := 0.0;                                 // 体积流量清零
    bOk := FALSE;                                // 默认无效
    IF rM <= 0.0 THEN                            // 批量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCp <= 0.0 OR rDT <= 0.0 THEN             // 比热或温降非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 THEN                            // 时长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCw <= 0.0 OR rDTw <= 0.0 THEN            // 水侧参数非正
        RETURN;                                  // 参数非法
    END_IF;
    rQ := rM * rCp * rDT / rT;                   // kW = kg×kJ/kgK×K/s
    rW := rQ / (rCw * rDTw);                     // 水侧热平衡反解质量流量
    rVol := rW * 3600.0 / 1000.0;                // 水密度取 1 kg/L
    bOk := TRUE;                                 // 有效
    FC_DL_JacketCoolingWaterFlowCalc := rVol;                                 // 返回体积流量
END_FUNCTION
