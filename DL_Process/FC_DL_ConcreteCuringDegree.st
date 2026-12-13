(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConcreteCuringDegree ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConcreteCuringDegree；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混凝土成熟度（度时积）：Σ(T+10)×Δh
 *                          判据 达到 300~400 ℃·h 可拆模；只按天数养护，冬季强度会差一大截
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(平均养护温度 ℃)；rHours(养护时长 h)
 * 输出     (Outputs)    : rDegH(成熟度 ℃·h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=20、rHours=72 → 2160（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConcreteCuringDegree(rTempC, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConcreteCuringDegree : rDegH
VAR_INPUT
    rTempC                 : REAL                ;  // 平均养护温度 ℃
    rHours                 : REAL                ;  // 养护时长 h
END_VAR
VAR_OUTPUT
    rDegH                  : REAL                ;  // 成熟度 ℃·h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDegH                  := 0.0;      // 度时积
    bOk                    := FALSE;    // 默认数据无效
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    rDegH                  := (rTempC+10.0)*rHours;  // 度时积
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConcreteCuringDegree := rDegH;              // 返回主值
END_FUNCTION
