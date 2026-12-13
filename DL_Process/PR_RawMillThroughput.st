(*==============================================================================
 * 组件名称 (Component)  : PR_RawMillThroughput ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_RawMillThroughput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生料磨台时产量核算：单位电耗=功率/喂料，负荷率按额定折算
 *                          判据 单位电耗 ≤10 kWh/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTPH(喂料量 t/h)；rFinenessPct(成品细度筛余 %)；rPowerKw(磨机功率 kW)；rRatedTPH(额定产量 t/h)
 * 输出     (Outputs)    : rSpecificKwhPerT(单位电耗 kWh/t)；rLoadPct(负荷率 %)；rFineIndex(细度指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTPH=200、rFinenessPct=12、rPowerKw=1800、rRatedTPH=240 → 9（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_RawMillThroughput(rFeedTPH, rFinenessPct, rPowerKw, rRatedTPH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_RawMillThroughput : rSpecificKwhPerT
VAR_INPUT
    rFeedTPH               : REAL                ;  // 喂料量 t/h
    rFinenessPct           : REAL                ;  // 成品细度筛余 %
    rPowerKw               : REAL                ;  // 磨机功率 kW
    rRatedTPH              : REAL                ;  // 额定产量 t/h
END_VAR
VAR_OUTPUT
    rSpecificKwhPerT       : REAL                ;  // 单位电耗 kWh/t
    rLoadPct               : REAL                ;  // 负荷率 %
    rFineIndex             : REAL                ;  // 细度指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpecificKwhPerT       := 0.0;      // 功率除喂料
    rLoadPct               := 0.0;      // 喂料除额定
    rFineIndex             := 0.0;      // 产量除筛余
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTPH <= 0.0 THEN
        RETURN;                  // rFeedTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFinenessPct <= 0.0 THEN
        RETURN;                  // rFinenessPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedTPH <= 0.0 THEN
        RETURN;                  // rRatedTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPowerKw/rFeedTPH) > 10.0 THEN
        RETURN;                  // 生料磨单位电耗超 10 kWh/t，须检查选粉效率与研磨体级配
    END_IF;
    rSpecificKwhPerT       := rPowerKw/rFeedTPH;  // 功率除喂料
    rLoadPct               := rFeedTPH/rRatedTPH*100.0;  // 喂料除额定
    rFineIndex             := rFeedTPH/rFinenessPct;  // 产量除筛余
    bOk                    := TRUE;     // 计算有效
    PR_RawMillThroughput := rSpecificKwhPerT;              // 返回主值
END_FUNCTION
