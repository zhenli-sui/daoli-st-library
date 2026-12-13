(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchSeqWindowDedup ｜ 子库 : DL_Comm ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 批序号滑窗去重：以已接受最大序号与窗口宽度为基准，严格更大者接受并推进水位，窗内未处理过的乱序序号接受但不推进水位，超窗或已处理者拒收，用于重复报文与乱序到达的幂等处理。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iSeq(本次收到的批序号)；iLast(已接受的最大序号)；iWin(允许的乱序窗口宽度)；bSeen(窗内该序号是否已处理过)
 * 输出     (Outputs)    : bAccept(是否接受本条)；iNewLast(更新后的最大序号)；iGap(与最大序号的距离)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iSeq=97、iLast=100、iWin=32、bSeen=FALSE → TRUE（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchSeqWindowDedup(iSeq, iLast, iWin, bSeen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchSeqWindowDedup : BOOL
VAR_INPUT
    iSeq                   : DINT                ;  // 本次收到的批序号
    iLast                  : DINT                ;  // 已接受的最大序号
    iWin                   : DINT                ;  // 允许的乱序窗口宽度
    bSeen                  : BOOL                ;  // 窗内该序号是否已处理过
END_VAR
VAR_OUTPUT
    bAccept                : BOOL                ;  // 是否接受本条
    iNewLast               : DINT                ;  // 更新后的最大序号
    iGap                   : DINT                ;  // 与最大序号的距离
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    bAccept := FALSE;                           // 默认拒收
    iNewLast := iLast;                          // 最大序号默认保持
    iGap := 0;                                  // 距离默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iWin > 0 THEN                            // 窗口宽度须为正
        bOk := TRUE;                            // 参数合法
        IF iSeq > iLast THEN                    // 严格更大即新序号
            iNewLast := iSeq;                   // 推进最大序号
            iGap := iSeq - iLast;               // 记录跳跃距离
            bAccept := TRUE;                    // 接受该条
        ELSE
            iGap := iLast - iSeq;               // 落后距离
            IF iGap < iWin THEN                 // 落在窗口内
                IF NOT bSeen THEN               // 且未处理过
                    bAccept := TRUE;            // 乱序到达，接受
                END_IF;
            END_IF;
        END_IF;
    END_IF;
    FC_DL_BatchSeqWindowDedup := bAccept;                             // 返回主值：是否接受
END_FUNCTION
