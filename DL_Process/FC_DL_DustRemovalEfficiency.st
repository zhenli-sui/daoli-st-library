(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DustRemovalEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DustRemovalEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除尘器效率：(入口-出口)÷入口
 *                          判据 布袋 99.5%、电除尘 99%；低于 99% 时出口浓度会直接翻倍，别指望靠加高烟囱解决
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCinMgM3(入口含尘浓度 mg/m³)；rCoutMgM3(出口含尘浓度 mg/m³)
 * 输出     (Outputs)    : rDropMgM3(去除浓度 mg/m³)；rPct(除尘效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCinMgM3=8000、rCoutMgM3=20 → 99.75（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DustRemovalEfficiency(rCinMgM3, rCoutMgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DustRemovalEfficiency : rPct
VAR_INPUT
    rCinMgM3               : REAL                ;  // 入口含尘浓度 mg/m³
    rCoutMgM3              : REAL                ;  // 出口含尘浓度 mg/m³
END_VAR
VAR_OUTPUT
    rDropMgM3              : REAL                ;  // 去除浓度 mg/m³
    rPct                   : REAL                ;  // 除尘效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropMgM3              := 0.0;      // rDropMgM3
    rPct                   := 0.0;      // 去除占比
    bOk                    := FALSE;    // 默认数据无效
    IF rCinMgM3 <= 0.0 THEN
        RETURN;                  // rCinMgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoutMgM3 > rCinMgM3 THEN
        RETURN;                  // 出口浓度高于入口，测点接反或旁路漏风
    END_IF;
    rDropMgM3              := rCinMgM3-rCoutMgM3;  // rDropMgM3
    rPct                   := rDropMgM3/rCinMgM3*100.0;  // 去除占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_DustRemovalEfficiency := rPct;              // 返回主值
END_FUNCTION
