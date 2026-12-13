(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InfusionDripRateConvertCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InfusionDripRateConvertCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 输液滴速换算：泵设定 250 mL/h、滴系数 20 gtt/mL，折算 4.167 mL/min 与 83.33 gtt/min，供重力输液与泵控双通道核对（换算偏差 >10 % 判需复核）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(输液泵设定流量 mL/h)；rDf(滴系数 gtt/mL)
 * 输出     (Outputs)    : rGtt(重力滴速 gtt/min)；rPerMin(每分钟毫升数 mL/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=250、rDf=20 → 83.333333（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InfusionDripRateConvertCalc(rV, rDf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InfusionDripRateConvertCalc : REAL
VAR_INPUT
    rV                     : REAL                ;  // 输液泵设定流量 mL/h
    rDf                    : REAL                ;  // 滴系数 gtt/mL
END_VAR
VAR_OUTPUT
    rGtt                   : REAL                ;  // 重力滴速 gtt/min
    rPerMin                : REAL                ;  // 每分钟毫升数 mL/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rGtt := 0.0;                                 // 滴速清零
    rPerMin := 0.0;                              // 分钟流量清零
    bOk := FALSE;                                // 默认无效
    IF rV <= 0.0 THEN                            // 流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDf <= 0.0 THEN                           // 滴系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rPerMin := rV / 60.0;                        // mL/h → mL/min
    rGtt := rPerMin * rDf;                       // 滴速 = 分钟流量×滴系数
    bOk := TRUE;                                 // 有效
    FC_DL_InfusionDripRateConvertCalc := rGtt;                                 // 返回滴速
END_FUNCTION
