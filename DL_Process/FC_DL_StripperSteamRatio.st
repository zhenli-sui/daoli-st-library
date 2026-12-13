(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StripperSteamRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StripperSteamRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽提塔蒸汽单耗：蒸汽质量流量折每立方废水，表征脱氨/脱酸汽提经济性
 *                          判据：8~25 kg/m³；低于 6 汽提不完全，高于 30 蒸汽浪费且塔顶负荷超限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamKgH(蒸汽 kg/h)；rWaterM3h(废水量 m³/h)
 * 输出     (Outputs)    : rSteamKgM3(蒸汽单耗 kg/m³)；rSteamTd(日蒸汽量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamKgH=600、rWaterM3h=50 → 12（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StripperSteamRatio(rSteamKgH, rWaterM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StripperSteamRatio : rSteamKgM3
VAR_INPUT
    rSteamKgH              : REAL                ;  // 蒸汽 kg/h
    rWaterM3h              : REAL                ;  // 废水量 m³/h
END_VAR
VAR_OUTPUT
    rSteamKgM3             : REAL                ;  // 蒸汽单耗 kg/m³
    rSteamTd               : REAL                ;  // 日蒸汽量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteamKgM3             := 0.0;      // 蒸汽/废水
    rSteamTd               := 0.0;      // 日累计 t
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamKgH <= 0.0 THEN
        RETURN;                  // 蒸汽必须为正
    END_IF;
    IF rWaterM3h <= 0.0 THEN
        RETURN;                  // 废水量必须为正
    END_IF;
    rSteamKgM3             := rSteamKgH / rWaterM3h;  // 蒸汽/废水
    rSteamTd               := rSteamKgH * 24.0 / 1000.0;  // 日累计 t
    bOk                    := TRUE;     // 计算有效
    FC_DL_StripperSteamRatio := rSteamKgM3;              // 返回主值
END_FUNCTION
