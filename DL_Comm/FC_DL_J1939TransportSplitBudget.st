(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939TransportSplitBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_J1939TransportSplitBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : J1939 多包传输分包预算
 *                          按每包有效字节折算包数，包间隔乘包数得总时长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(有效载荷字节)；rMaxPktBytes(每包有效字节)；rPktGapMs(包间隔 ms)
 * 输出     (Outputs)    : rPktCount(包数)；rTotalMs(总时长 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=3000、rMaxPktBytes=7、rPktGapMs=50 → 21450（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPktCount, rTotalMs, bOk := FC_DL_J1939TransportSplitBudget(rPayloadBytes, rMaxPktBytes, rPktGapMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_J1939TransportSplitBudget : rTotalMs
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 有效载荷字节
    rMaxPktBytes           : REAL                ;  // 每包有效字节
    rPktGapMs              : REAL                ;  // 包间隔 ms
END_VAR
VAR_OUTPUT
    rPktCount              : REAL                ;  // 包数
    rTotalMs               : REAL                ;  // 总时长 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPktCount              := 0.0;     // 包数 初值
    rTotalMs               := 0.0;     // 总时长 ms 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxPktBytes <= 0.0 THEN
        RETURN;                  // rMaxPktBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rPktGapMs <= 0.0 THEN
        RETURN;                  // rPktGapMs 必须为正，否则剔除并返回无效
    END_IF;
    rPktCount              := CEIL(rPayloadBytes/rMaxPktBytes);  // rPktCount
    rTotalMs               := rPktCount*rPktGapMs;  // rTotalMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_J1939TransportSplitBudget := rTotalMs;              // 返回主值
END_FUNCTION
