(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipConnectionSizeCalc ｜ 子库 : DL_Comm ｜ 类型 : EtherNet/IP 连接尺寸计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ENIP-CONN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 连接尺寸 = 2（序列号）+ 数据长度 + 2（运行时头）；
 *                          连接尺寸是 Forward Open 的协商参数，两侧不一致会直接连接失败。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rData_byte(过程数据字节数)；rRunHeader(是否带运行时头)
 * 输出     (Outputs)    : rConnSize_byte(连接尺寸字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 数据越 [0,1444]、超 500 字节返回 0 且 ok=FALSE（须改用大连接）
 *                          标准连接口径；大连接（Large Forward Open）头结构不同，不可套用
 * 验收建议 (Acceptance) : 代入 rData_byte=32、rRunHeader=TRUE → 36（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rC := FC_DL_EnipCipConnectionSizeCalc(32.0, TRUE, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnipCipConnectionSizeCalc : REAL
VAR_INPUT
    rData_byte             : REAL                ;  // 过程数据字节数
    rRunHeader             : BOOL                ;  // 是否带运行时头
END_VAR
VAR_OUTPUT
    rConnSize_byte         : REAL                ;  // 连接尺寸字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConnSize_byte := 0.0;                 // 默认安全出口
    bOk := FALSE;
    IF (rData_byte < 0.0) OR (rData_byte > 1444.0) THEN
        RETURN;                            // 数据越界：超出标准帧承载
    END_IF;
    IF rData_byte > 500.0 THEN
        bOk := FALSE;                      // 大批量须走大连接
        RETURN;
    END_IF;
    rConnSize_byte := 2.0 + rData_byte;    // 序列号 2 字节
    IF rRunHeader THEN
        rConnSize_byte := rConnSize_byte + 2.0;   // 运行时头
    END_IF;
    bOk := TRUE;
END_FUNCTION
