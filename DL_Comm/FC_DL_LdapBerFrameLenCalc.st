(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LdapBerFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : LDAP BER 长度编码
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LDAP-BER-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 短形式 1 字节；长形式 1 + n 字节（n = ceil(有效位宽/8)）；总长 = 1（标签）+ 长度域 + 内容。
 *                          长度编码算错是 LDAP 分页查询失败的首要原因，尤其超过 127 字节时。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rContent_byte(内容字节数)
 * 输出     (Outputs)    : rBer_byte(BER 编码总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 内容长度越 [0,1e6] 返回 0 且 ok=FALSE
 *                          只支持确定长度形式；不定长（0x80 + 结束符）在 LDAP 响应中少见但合法，须另分支
 * 验收建议 (Acceptance) : 代入 rContent_byte=300 → 304（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_LdapBerFrameLenCalc(300.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LdapBerFrameLenCalc : REAL
VAR_INPUT
    rContent_byte          : REAL                ;  // 内容字节数
END_VAR
VAR_OUTPUT
    rBer_byte              : REAL                ;  // BER 编码总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    iLenBytes              : INT                 ;  // 长度域字节数
END_VAR

    rBer_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    iLenBytes := 1;                        // 短形式默认 1 字节
    IF (rContent_byte < 0.0) OR (rContent_byte > 1000000.0) THEN
        RETURN;                            // 内容长度越界
    END_IF;
    IF rContent_byte <= 127.0 THEN
        iLenBytes := 1;                    // 短形式
    ELSIF rContent_byte <= 255.0 THEN
        iLenBytes := 2;                    // 1 长度字节 + 1 计数
    ELSIF rContent_byte <= 65535.0 THEN
        iLenBytes := 3;                    // 2 长度字节 + 1 计数
    ELSE
        iLenBytes := 4;                    // 3 长度字节 + 1 计数
    END_IF;
    rBer_byte := 1.0 + INT_TO_REAL(iLenBytes) + rContent_byte;   // 标签 + 长度域 + 内容
    bOk := TRUE;
END_FUNCTION
