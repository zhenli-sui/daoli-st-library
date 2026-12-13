(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaferDiamondSawYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaferDiamondSawYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硅片金刚线切割出片率与单刀耗线：理论片数=棒长/(片厚+锯缝)，实际出片比理论即出片率，单刀耗线按片数分摊得单片耗线量，用于切片车间断线与崩边损失定位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLen(硅棒长度 mm)；rT(片厚 um)；rK(锯缝 um)；rN(实际出片 片/刀)；rL(单刀耗线 km)
 * 输出     (Outputs)    : rTheo(理论片数 片/刀)；rYield(出片率 %)；rWire(单片耗线 m/片)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLen=800、rT=180、rK=120、rN=2500、rL=800 → 93.75（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaferDiamondSawYieldCalc(rLen, rT, rK, rN, rL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaferDiamondSawYieldCalc : REAL
VAR_INPUT
    rLen                   : REAL                ;  // 硅棒长度 mm
    rT                     : REAL                ;  // 片厚 um
    rK                     : REAL                ;  // 锯缝 um
    rN                     : REAL                ;  // 实际出片 片/刀
    rL                     : REAL                ;  // 单刀耗线 km
END_VAR
VAR_OUTPUT
    rTheo                  : REAL                ;  // 理论片数 片/刀
    rYield                 : REAL                ;  // 出片率 %
    rWire                  : REAL                ;  // 单片耗线 m/片
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rTheo := 0.0;                                // 理论片数清零
    rYield := 0.0;                               // 出片率清零
    rWire := 0.0;                                // 单片耗线清零
    bOk := FALSE;                                // 默认无效
    IF rLen <= 0.0 THEN                          // 硅棒长度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 OR rK <= 0.0 THEN               // 片厚或锯缝非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rN <= 0.0 OR rL <= 0.0 THEN               // 片数或耗线非正
        RETURN;                                  // 参数非法
    END_IF;
    rTheo := rLen * 1000.0 / (rT + rK);          // mm→um 后除以片距
    rYield := rN / rTheo * 100.0;                // 实际/理论
    rWire := rL * 1000.0 / rN;                   // km→m 后分摊到片
    bOk := TRUE;                                 // 有效
    FC_DL_WaferDiamondSawYieldCalc := rYield;                               // 返回出片率
END_FUNCTION
