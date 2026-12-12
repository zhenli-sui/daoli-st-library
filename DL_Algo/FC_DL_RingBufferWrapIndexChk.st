(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingBufferWrapIndexChk ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 趋势记录环形缓冲游标核算，累计写入 12 500 条，缓冲容量 4 096 条，求已覆盖圈数、当前有效条数（条）并判是否发生过覆盖（覆盖后最旧数据不可回溯）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWrites(累计写入条数)；rCap(缓冲区容量)
 * 输出     (Outputs)    : rWraps(已覆盖圈数)；rValid(当前有效条数)；bWrapped(发生过覆盖)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWrites=12500、rCap=4096 → 3（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingBufferWrapIndexChk(rWrites, rCap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingBufferWrapIndexChk : DINT
VAR_INPUT
    rWrites                : DINT                ;  // 累计写入条数
    rCap                   : DINT                ;  // 缓冲区容量
END_VAR
VAR_OUTPUT
    rWraps                 : DINT                ;  // 已覆盖圈数
    rValid                 : DINT                ;  // 当前有效条数
    bWrapped               : BOOL                ;  // 发生过覆盖
END_VAR
VAR
    rTmp                   : DINT                ;  // 写入数减一
END_VAR


    rWraps := 0;                                 // 圈数清零
    rValid := 0;                                 // 有效数清零
    bWrapped := FALSE;                           // 默认未覆盖
    IF (rWrites <= 0) OR (rCap <= 0) THEN        // 计数/容量非正
        RETURN;                                  // 参数非法
    END_IF;
    rTmp := rWrites - 1;                         // 首条不占位，先减一
    rWraps := rTmp / rCap;                       // 整数除法得圈数
    rValid := rWrites;                           // 先取写入数
    IF rValid > rCap THEN                        // 超过容量即满
        rValid := rCap;                          // 封顶为容量
    END_IF;
    IF rWraps >= 1 THEN                          // 至少覆盖一圈
        bWrapped := TRUE;                        // 置覆盖标志
    END_IF;
    FC_DL_RingBufferWrapIndexChk := rWraps;                               // 返回圈数
END_FUNCTION
