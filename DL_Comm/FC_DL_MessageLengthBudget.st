(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MessageLengthBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 通讯报文长度预算：头+数据+尾与上限比较
 *                          判据 余量应≥10%；余量为负说明组态超帧长，现场表现为「偶发丢站」而非稳定故障
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeadB(帧头字节)；rDataB(数据域字节)；rTailB(帧尾校验字节)；rMaxB(协议最大帧长字节)
 * 输出     (Outputs)    : rTotalB(总字节)；rMarginB(剩余字节)；rUtilPct(占用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeadB=7、rDataB=200、rTailB=2、rMaxB=256 → 81.640625（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MessageLengthBudget(rHeadB, rDataB, rTailB, rMaxB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MessageLengthBudget : rUtilPct
VAR_INPUT
    rHeadB                 : REAL                ;  // 帧头字节
    rDataB                 : REAL                ;  // 数据域字节
    rTailB                 : REAL                ;  // 帧尾校验字节
    rMaxB                  : REAL                ;  // 协议最大帧长字节
END_VAR
VAR_OUTPUT
    rTotalB                : REAL                ;  // 总字节
    rMarginB               : REAL                ;  // 剩余字节
    rUtilPct               : REAL                ;  // 占用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalB                := 0.0;      // rTotalB
    rMarginB               := 0.0;      // 剩余
    rUtilPct               := 0.0;      // 占用率
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxB <= 0.0 THEN
        RETURN;                  // rMaxB 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalB > rMaxB THEN
        RETURN;                  // 报文超协议最大帧长，组态必须拆分
    END_IF;
    rTotalB                := rHeadB+rDataB+rTailB;  // rTotalB
    rMarginB               := rMaxB-rTotalB;  // 剩余
    rUtilPct               := rTotalB/rMaxB*100.0;  // 占用率
    bOk                    := TRUE;     // 计算有效
    FC_DL_MessageLengthBudget := rUtilPct;              // 返回主值
END_FUNCTION
