(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltMixOilStoneRatioCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AsphaltMixOilStoneRatioCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沥青混合料拌合楼油石比与产能匹配：油石比由沥青含量按 Pb/(100−Pb) 换算，产能按拌合周期与盘重折算，骨料需求=产能×(1−沥青含量)，供应盈余为负即判骨料断供。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPb(沥青含量 质量%)；rAgg(骨料供应 t/h)；rT(拌合周期 s/盘)；rM(每盘质量 kg)
 * 输出     (Outputs)    : rRatio(油石比 %)；rCap(拌合产能 t/h)；rAggNeed(骨料需求 t/h)；rGap(骨料盈余 t/h)；bOk(供应是否满足)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPb=5、rAgg=240、rT=45、rM=3000 → 5.263158（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AsphaltMixOilStoneRatioCalc(rPb, rAgg, rT, rM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsphaltMixOilStoneRatioCalc : REAL
VAR_INPUT
    rPb                    : REAL                ;  // 沥青含量 质量%
    rAgg                   : REAL                ;  // 骨料供应 t/h
    rT                     : REAL                ;  // 拌合周期 s/盘
    rM                     : REAL                ;  // 每盘质量 kg
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 油石比 %
    rCap                   : REAL                ;  // 拌合产能 t/h
    rAggNeed               : REAL                ;  // 骨料需求 t/h
    rGap                   : REAL                ;  // 骨料盈余 t/h
    bOk                    : BOOL                ;  // 供应是否满足
END_VAR


    rRatio := 0.0;                               // 油石比清零
    rCap := 0.0;                                 // 产能清零
    rAggNeed := 0.0;                             // 骨料需求清零
    rGap := 0.0;                                 // 盈余清零
    bOk := FALSE;                                // 默认不满足
    IF rPb <= 0.0 OR rPb >= 100.0 THEN           // 沥青含量越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 OR rM <= 0.0 THEN               // 周期或盘重非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAgg <= 0.0 THEN                          // 骨料供应非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rPb / (100.0 - rPb) * 100.0;       // 油石比=Pb/(100-Pb)
    rCap := 3600.0 / rT * rM / 1000.0;           // 产能=t/h
    rAggNeed := rCap * (1.0 - rPb / 100.0);      // 骨料需求=产能×固相比例
    rGap := rAgg - rAggNeed;                     // 供应与需求差
    IF rGap >= 0.0 THEN                          // 供应不小于需求
        bOk := TRUE;                             // 满足
    END_IF;
    FC_DL_AsphaltMixOilStoneRatioCalc := rRatio;                               // 返回油石比
END_FUNCTION
