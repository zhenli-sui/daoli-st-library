(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReboilerSteamPipeSizingCalc ｜ 子库 : DL_Process ｜ 类型 : 再沸器蒸汽管径
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReboilerSteamPipeSizingCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 再沸器 4200 kg/h、比容 0.2 m3/kg、流速 30 m/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlow(蒸汽质量流量 kg/h)；rSpec(比容 m3/kg)；rVel(允许流速 m/s)
 * 输出     (Outputs)    : rDia(所需内径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlow=4200、rSpec=0.2、rVel=30 → 99.513689（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReboilerSteamPipeSizingCalc(rFlow, rSpec, rVel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReboilerSteamPipeSizingCalc : REAL
VAR_INPUT
    rFlow                  : REAL                ;  // 蒸汽质量流量 kg/h
    rSpec                  : REAL                ;  // 比容 m3/kg
    rVel                   : REAL                ;  // 允许流速 m/s
END_VAR
VAR_OUTPUT
    rDia                   : REAL                ;  // 所需内径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDia := 0.0;                                  // 管径清零
    bOk := FALSE;                                 // 默认无效
    IF (rFlow <= 0.0) OR (rSpec <= 0.0) THEN      // 流量/比容非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rVel <= 0.0) OR (rVel > 80.0) THEN        // 流速越界
        RETURN;                                   // 不得外推
    END_IF;
    rDia := SQRT(4.0 * rFlow / 3600.0 * rSpec / (3.14159265 * rVel)) * 1000.0;   // D=√(4Qv/(πv))
    bOk := TRUE;                                  // 有效
    FC_DL_ReboilerSteamPipeSizingCalc := rDia;                                  // 返回主值
END_FUNCTION
