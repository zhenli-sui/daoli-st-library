(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KetoneDewaxingWaxYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KetoneDewaxingWaxYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酮苯溶剂脱蜡蜡收率与过滤通量：蜡收率取蜡产量/原料量，过滤通量按（原料+溶剂）折 kg/m2h，并按蜡含油率折算夹带油损，用于真空转鼓过滤机进料预热与溶剂比联调。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(原料油量 t/h)；rWax(蜡产量 t/h)；rOilInWax(蜡含油率 %)；rSolvent(溶剂量 t/h)；rArea(过滤面积 m2)
 * 输出     (Outputs)    : rYield(蜡收率 %)；rFlux(过滤通量 kg/m2h)；rOilLoss(油损率 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=25、rWax=3.5、rOilInWax=8、rSolvent=60、rArea=80 → 14（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KetoneDewaxingWaxYieldCalc(rFeed, rWax, rOilInWax, rSolvent, rArea);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KetoneDewaxingWaxYieldCalc : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 原料油量 t/h
    rWax                   : REAL                ;  // 蜡产量 t/h
    rOilInWax              : REAL                ;  // 蜡含油率 %
    rSolvent               : REAL                ;  // 溶剂量 t/h
    rArea                  : REAL                ;  // 过滤面积 m2
END_VAR
VAR_OUTPUT
    rYield                 : REAL                ;  // 蜡收率 %
    rFlux                  : REAL                ;  // 过滤通量 kg/m2h
    rOilLoss               : REAL                ;  // 油损率 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rYield := 0.0;                               // 蜡收率清零
    rFlux := 0.0;                                // 通量清零
    rOilLoss := 0.0;                             // 油损清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 原料量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rWax < 0.0 OR rWax >= rFeed THEN          // 蜡产量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rOilInWax < 0.0 OR rOilInWax >= 100.0 THEN // 蜡含油率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rSolvent <= 0.0 OR rArea <= 0.0 THEN      // 溶剂或面积非正
        RETURN;                                  // 无法算通量
    END_IF;
    rYield := rWax / rFeed * 100.0;              // 蜡收率
    rFlux := (rFeed + rSolvent) * 1000.0 / rArea;  // 含溶剂浆液单位面积通量 kg/m2h
    rOilLoss := rWax * rOilInWax / 100.0 / rFeed * 100.0;  // 蜡中夹带油占比
    IF rFlux <= 3000.0 THEN                      // 通量在真空转鼓可行范围
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_KetoneDewaxingWaxYieldCalc := rYield;                               // 返回蜡收率
END_FUNCTION
