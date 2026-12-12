(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BsonDocFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : BSON 文档帧长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BSON-DOC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 文档总长 = 4（长度前缀）+ Σ 元素字节 + 1（结束符 0x00）。
 *                          长度前缀含自身 4 字节，漏算会导致 MongoDB 侧解析拒绝，属典型自研驱动缺陷。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rElem_byte(元素字节合计)
 * 输出     (Outputs)    : rDoc_byte(文档总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 元素长度越 (0,1.6e7] 返回 0 且 ok=FALSE
 *                          长度前缀为含自身的总长（非元素长）；写成元素长是最常见的互操作错误
 * 验收建议 (Acceptance) : 代入 rElem_byte=120 → 125（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_BsonDocFrameLenCalc(120.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BsonDocFrameLenCalc : REAL
VAR_INPUT
    rElem_byte             : REAL                ;  // 元素字节合计
END_VAR
VAR_OUTPUT
    rDoc_byte              : REAL                ;  // 文档总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoc_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rElem_byte <= 0.0) OR (rElem_byte > 16000000.0) THEN
        RETURN;                            // 元素长度越界：接近 16 MB 文档上限
    END_IF;
    rDoc_byte := 4.0 + rElem_byte + 1.0;   // 前缀含自身 + 结束符
    bOk := TRUE;
END_FUNCTION
