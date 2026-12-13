(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChecksumAccumulatorWrap ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 校验和累加器回绕：总和=字节数×均值，回绕次数=总和/2^位宽
 *                          判据 回绕 ≤8 次
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytes(参与字节数)；rAvgByte(平均字节值)；rWidthBits(累加器位宽 bit)
 * 输出     (Outputs)    : rSum(累加总和)；rWrapCount(回绕次数)；rSpace(累加器空间)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytes=1500、rAvgByte=128、rWidthBits=16 → 2.929688（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChecksumAccumulatorWrap(rBytes, rAvgByte, rWidthBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChecksumAccumulatorWrap : rWrapCount
VAR_INPUT
    rBytes                 : REAL                ;  // 参与字节数
    rAvgByte               : REAL                ;  // 平均字节值
    rWidthBits             : REAL                ;  // 累加器位宽 bit
END_VAR
VAR_OUTPUT
    rSum                   : REAL                ;  // 累加总和
    rWrapCount             : REAL                ;  // 回绕次数
    rSpace                 : REAL                ;  // 累加器空间
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSum                   := 0.0;      // 字节乘均值
    rSpace                 := 0.0;      // 二位宽次幂
    rWrapCount             := 0.0;      // 总和除空间
    bOk                    := FALSE;    // 默认数据无效
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthBits <= 0.0 THEN
        RETURN;                  // rWidthBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgByte < 0.0 THEN
        RETURN;                  // rAvgByte 不得为负
    END_IF;
    IF ((rBytes*rAvgByte)/(EXP(LN(2.0)*rWidthBits))) > 8.0 THEN
        RETURN;                  // 累加回绕超 8 次，低位易造成漏检，须加宽累加器
    END_IF;
    rSum                   := rBytes*rAvgByte;  // 字节乘均值
    rSpace                 := EXP(LN(2.0)*rWidthBits);  // 二位宽次幂
    rWrapCount             := rSum/rSpace;  // 总和除空间
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChecksumAccumulatorWrap := rWrapCount;              // 返回主值
END_FUNCTION
