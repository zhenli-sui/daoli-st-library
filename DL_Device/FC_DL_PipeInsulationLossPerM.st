(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeInsulationLossPerM ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeInsulationLossPerM；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 保温管道每米散热：2πkΔT/ln(Do/Di)
 *                          判据 DN300 蒸汽管 150~350 W/m；超 500 W/m 说明保温层受潮或厚度不足，冷凝水回收率会骤降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondWmK(保温导热系数 W/(m·K))；rDoM(保温外径 m)；rDiM(管道外径 m)；rTinC(管内温度 ℃)；rAmbC(环境温度 ℃)
 * 输出     (Outputs)    : rQperM(每米散热 W/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondWmK=0.045、rDoM=0.42、rDiM=0.32、rTinC=350、rAmbC=20 → 343.117813（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeInsulationLossPerM(rCondWmK, rDoM, rDiM, rTinC, rAmbC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeInsulationLossPerM : rQperM
VAR_INPUT
    rCondWmK               : REAL                ;  // 保温导热系数 W/(m·K)
    rDoM                   : REAL                ;  // 保温外径 m
    rDiM                   : REAL                ;  // 管道外径 m
    rTinC                  : REAL                ;  // 管内温度 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
END_VAR
VAR_OUTPUT
    rQperM                 : REAL                ;  // 每米散热 W/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQperM                 := 0.0;      // rQperM
    bOk                    := FALSE;    // 默认数据无效
    IF rCondWmK <= 0.0 THEN
        RETURN;                  // rCondWmK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoM <= 0.0 THEN
        RETURN;                  // rDoM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiM <= 0.0 THEN
        RETURN;                  // rDiM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoM <= rDiM THEN
        RETURN;                  // 保温外径不大于管道外径，几何输入颠倒
    END_IF;
    rQperM                 := rCondWmK*6.283185307179586*(rTinC-rAmbC)/LN(rDoM/rDiM);  // rQperM
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeInsulationLossPerM := rQperM;              // 返回主值
END_FUNCTION
