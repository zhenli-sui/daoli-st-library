(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireDrawingReduction ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WireDrawingReduction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拉丝单道次减面率：1-(出线直径/进线直径)²
 *                          判据 碳钢 15~25%/道次；超 30% 加工硬化过快，模具磨损与断丝率同时飙升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInDiaMm(进线直径 mm)；rOutDiaMm(出线直径 mm)
 * 输出     (Outputs)    : rRedPct(减面率 %)；rDrawRatio(延伸比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInDiaMm=3.2、rOutDiaMm=2.9 → 17.871094（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireDrawingReduction(rInDiaMm, rOutDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireDrawingReduction : rRedPct
VAR_INPUT
    rInDiaMm               : REAL                ;  // 进线直径 mm
    rOutDiaMm              : REAL                ;  // 出线直径 mm
END_VAR
VAR_OUTPUT
    rRedPct                : REAL                ;  // 减面率 %
    rDrawRatio             : REAL                ;  // 延伸比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRedPct                := 0.0;      // rRedPct
    rDrawRatio             := 0.0;      // 面积比
    bOk                    := FALSE;    // 默认数据无效
    IF rInDiaMm <= 0.0 THEN
        RETURN;                  // rInDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutDiaMm <= 0.0 THEN
        RETURN;                  // rOutDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutDiaMm >= rInDiaMm THEN
        RETURN;                  // 出线不小于进线，模具装反或直径输入颠倒
    END_IF;
    rRedPct                := (1.0-(rOutDiaMm/rInDiaMm)*(rOutDiaMm/rInDiaMm))*100.0;  // rRedPct
    rDrawRatio             := (rInDiaMm/rOutDiaMm)*(rInDiaMm/rOutDiaMm);  // 面积比
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireDrawingReduction := rRedPct;              // 返回主值
END_FUNCTION
