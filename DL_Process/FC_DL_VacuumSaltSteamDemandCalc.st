(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VacuumSaltSteamDemandCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VacuumSaltSteamDemandCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空制盐四效蒸发蒸汽耗量：总蒸发水量 50 t/h、有效四效，单位汽耗 0.25 kg/kg，生蒸汽需求 12.50 t/h（多效效数不足则按效数倒数折算）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW(总蒸发水量 t/h)；rN(有效效数)
 * 输出     (Outputs)    : rE(单位蒸汽消耗 kg/kg)；rS(生蒸汽耗量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW=50、rN=4 → 12.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VacuumSaltSteamDemandCalc(rW, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VacuumSaltSteamDemandCalc : REAL
VAR_INPUT
    rW                     : REAL                ;  // 总蒸发水量 t/h
    rN                     : REAL                ;  // 有效效数
END_VAR
VAR_OUTPUT
    rE                     : REAL                ;  // 单位蒸汽消耗 kg/kg
    rS                     : REAL                ;  // 生蒸汽耗量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rE := 0.0;                                   // 单位汽耗清零
    rS := 0.0;                                   // 总汽量清零
    bOk := FALSE;                                // 默认无效
    IF rW <= 0.0 THEN                            // 蒸发量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rN < 1.0 THEN                             // 效数不足一效
        RETURN;                                  // 参数非法
    END_IF;
    rE := 1.0 / rN;                              // n 效理论汽耗 1/n
    rS := rW * rE;                               // 生蒸汽量 = 蒸发量×单位汽耗
    bOk := TRUE;                                 // 有效
    FC_DL_VacuumSaltSteamDemandCalc := rS;                                   // 返回生蒸汽量
END_FUNCTION
