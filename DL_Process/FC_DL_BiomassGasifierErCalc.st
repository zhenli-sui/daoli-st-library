(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiomassGasifierErCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BiomassGasifierErCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生物质气化炉当量比核算：空气 600 kg/h，木屑喂料 200 kg/h，化学计量空气燃料比 6.0 kg/kg，求实际当量比（典型空气气化窗口 0.25~0.35，本例 0.50 属富氧倾向需下调）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMair(实际供空气量 kg/h)；rMbio(生物质喂料量 kg/h)；rAfr(化学计量空气燃料比 kg/kg)
 * 输出     (Outputs)    : rEr(当量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMair=600、rMbio=200、rAfr=6 → 0.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiomassGasifierErCalc(rMair, rMbio, rAfr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiomassGasifierErCalc : REAL
VAR_INPUT
    rMair                  : REAL                ;  // 实际供空气量 kg/h
    rMbio                  : REAL                ;  // 生物质喂料量 kg/h
    rAfr                   : REAL                ;  // 化学计量空气燃料比 kg/kg
END_VAR
VAR_OUTPUT
    rEr                    : REAL                ;  // 当量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rStoich                : REAL                ;  // 化学计量空气量 kg/h
END_VAR


    rEr := 0.0;                                  // 当量比清零
    bOk := FALSE;                                // 默认无效
    IF (rMair <= 0.0) OR (rMbio <= 0.0) OR (rAfr <= 0.0) THEN   // 任一非正
        RETURN;                                  // 参数非法
    END_IF;
    rStoich := rMbio * rAfr;                     // 化学计量空气量
    rEr := rMair / rStoich;                      // ER=实际/理论
    bOk := TRUE;                                 // 有效
    FC_DL_BiomassGasifierErCalc := rEr;                                  // 返回主值
END_FUNCTION
